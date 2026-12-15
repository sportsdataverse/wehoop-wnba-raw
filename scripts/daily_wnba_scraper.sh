#!/bin/bash
# Scrape raw WNBA daily datasets per season:
#   schedules, per-game JSON (PBP), team rosters, player season stats,
#   player core (identity/bio), team season stats, standings,
#   per-game rosters, per-game officials.
#
# Mirrors the step order in .github/workflows/daily_wnba_raw.yml so local
# runs and CI runs produce the same on-disk output. Draft is annual and
# lives in scripts/annual_wnba_draft_scraper.sh — do not add it here, it
# would re-trigger the downstream draft pipeline every day.
#
# Usage: bash scripts/daily_wnba_scraper.sh [-s 2025 -e 2025] [-r false]
#   (no -s/-e: the current season, see "Season resolution" below)


# Commit + push, surviving a remote that moved while the build was running.
#
# Pulling BEFORE staging can only abort: the build has just rewritten tracked
# parquet/csv/json, so `git pull` refuses with "Your local changes would be
# overwritten by merge". The old form then committed anyway, pushed into a
# non-fast-forward rejection, and swallowed it -- a GREEN job that published
# nothing (wehoop-wnba-data 32192069433/32192069566, hoopR-nba-data 32204419012).
#
# Stage and commit FIRST so the tree is clean, then reconcile. `rebase --merge`
# rather than `pull --rebase`: the default am backend base64-encodes every blob
# it replays, which crawls on these binary-asset repos.
sdv_commit_push() {
  local msg="$1"; shift
  # Rotate any tracked *.log over 50 MiB before staging: GitHub's pre-receive hook rejects a
  # push carrying a blob over 100 MiB, and every later push then carries it too (2026-09-30,
  # cfb_player_stats_logfile_2026.log at 105 MB). A no-op where the droplet helper is absent.
  [ -x "${SDV_ROTATE_LOGS:-/mnt/sdv_repos/bin/rotate_tracked_logs.sh}" ] && "${SDV_ROTATE_LOGS:-/mnt/sdv_repos/bin/rotate_tracked_logs.sh}" -- "$@"
  git add -- "$@" >/dev/null 2>&1 || true
  if git diff --cached --quiet; then
    echo "nothing to commit for: $msg"
    return 0
  fi
  git commit -m "$msg" >/dev/null || { echo "::warning ::commit failed: $msg"; return 1; }
  local attempt
  for attempt in 1 2 3; do
    if git push origin HEAD >/dev/null 2>&1; then
      echo "pushed: $msg (attempt $attempt)"
      return 0
    fi
    echo "push rejected (attempt $attempt); syncing with origin"
    git fetch --quiet origin main || true
    if ! git rebase --merge origin/main >/dev/null 2>&1; then
      git rebase --abort >/dev/null 2>&1 || true
      echo "::error ::cannot rebase onto origin/main for: $msg"
      return 1
    fi
  done
  echo "::error ::push still rejected after 3 attempts: $msg"
  return 1
}

# Season resolution. With -s/-e omitted the run scrapes the current WNBA season,
# so the crontab need not hard-code a year; an explicit -s/-e always wins, and
# either one alone sets both ends. A WNBA season is the calendar year it is
# played in (May-October) and rolls over on May 1 (UTC): May-Dec of year Y -> Y,
# Jan-Apr -> Y-1 (the season just finished). Same rule as sportsdataverse-py's
# most_recent_wnba_season().
#   check: bash scripts/daily_wnba_scraper.sh --print-season [-s 2026 -e 2026 -r true]
#          parses the arguments, prints the resolved values and exits: no scrape,
#          no interpreter, no git.
# SDV_SEASON_DATE=YYYY-MM-DD stands in for today (tests and what-if checks).
sdv_current_season() {
  local today="${SDV_SEASON_DATE:-$(date -u +%Y-%m-%d)}"
  if ! [[ "$today" =~ ^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$ ]]; then
    echo "ERROR: season date must be YYYY-MM-DD, got '$today'" >&2
    return 1
  fi
  local year=$((10#${today:0:4})) month=$((10#${today:5:2}))
  if [ "$month" -ge 5 ]; then echo "$year"; else echo $((year - 1)); fi
}

PRINT_SEASON=false
_args=()
for _a in "$@"; do
  if [ "$_a" = "--print-season" ]; then PRINT_SEASON=true; else _args+=("$_a"); fi
done
set -- ${_args[@]+"${_args[@]}"}

while getopts s:e:r: flag
do
    case "${flag}" in
        s) START_YEAR=${OPTARG};;
        e) END_YEAR=${OPTARG};;
        r) RESCRAPE=${OPTARG};;
        # An unknown or malformed option (e.g. --print-season=true) stops here
        # instead of falling through into a live run.
        \?) echo "usage: bash scripts/daily_wnba_scraper.sh [--print-season] [-s YYYY -e YYYY] [-r true|false]" >&2; exit 2;;
    esac
done
# getopts stops at the first non-option word; a leftover one (a bare year, an
# em-dash flag) would otherwise run the default season unasked.
shift $((OPTIND - 1))
if [ $# -gt 0 ]; then
  echo "unexpected argument: $1" >&2; echo "usage: bash scripts/daily_wnba_scraper.sh [--print-season] [-s YYYY -e YYYY] [-r true|false]" >&2; exit 2
fi

if [ -z "${START_YEAR:-}" ] && [ -z "${END_YEAR:-}" ]; then
  START_YEAR=$(sdv_current_season) || exit 2
fi
START_YEAR=${START_YEAR:-$END_YEAR}
END_YEAR=${END_YEAR:-$START_YEAR}
RESCRAPE=${RESCRAPE:-true}
# getopts takes the next word as an option's value even when it is another
# flag (-s -e 2027 sets START_YEAR=-e), so check the resolved values too.
if ! [[ "$START_YEAR" =~ ^[0-9]{4}$ && "$END_YEAR" =~ ^[0-9]{4}$ ]] || [[ "$RESCRAPE" == -* ]]; then
  echo "invalid arguments: START_YEAR='$START_YEAR' END_YEAR='$END_YEAR' RESCRAPE='$RESCRAPE'" >&2
  echo "usage: bash scripts/daily_wnba_scraper.sh [--print-season] [-s YYYY -e YYYY] [-r true|false]" >&2; exit 2
fi
if [ "$PRINT_SEASON" = true ]; then
  printf 'START_YEAR=%s\nEND_YEAR=%s\nRESCRAPE=%s\n' "$START_YEAR" "$END_YEAR" "$RESCRAPE"
  exit 0
fi
echo "Seasons set to: $START_YEAR-$END_YEAR"
echo "Rescrape set to: $RESCRAPE"
mkdir -p logs

# Resolve the interpreter once, via the shared resolver. Deliberately not
# `uv run`: that resyncs the venv to the lockfile mid-sweep (it can swap
# sportsdataverse under a running multi-hour scrape) and makes uv a RUNTIME
# dependency of every scrape. Build the venv ahead of time with `uv sync`.
# shellcheck source=scripts/_venv.sh
. "$(dirname "${BASH_SOURCE[0]}")/_venv.sh"
PY="$SDV_PY"
echo "Interpreter: $PY"

# The resolver's last-resort ambient-python fallback is only safe with this
# check -- see sdv_preflight in scripts/_venv.sh. These are the imports the
# nine scrapers below make, so a wrong interpreter stops the run right here
# instead of failing all nine, one identical ModuleNotFoundError at a time.
sdv_preflight sportsdataverse.scrape.espn.cli sportsdataverse.wnba

# Scraper failures used to be swallowed: each scraper ran bare, so a crash left
# the loop running, the partial day got committed, and the job still exited 0.
# Four scrapers sat dead for two sportsdataverse-py release cycles that way --
# aborting at import on a renamed symbol, every day, silently green.
#
# run_scraper keeps that resilience (one dead scraper must not stop the others,
# and whatever DID scrape should still be committed) but records the failure so
# the run goes RED at the end and someone actually looks.
#
# NOTE: the scrapers run inside `{ ... } | tee`, and a pipe is a SUBSHELL -- a
# counter variable incremented in there is discarded when it exits. That's why
# failures go to a FILE. Do not "simplify" this to a FAILED=$((FAILED+1)) var.
FAILLOG=$(mktemp "/tmp/wehoop_wnba_raw_failures.XXXXXX")
trap 'rm -f "$FAILLOG"' EXIT

run_scraper() {
    local label="$1"; shift
    "$@"
    local rc=$?
    if [ "$rc" -ne 0 ]; then
        echo "!!! SCRAPER FAILED (rc=$rc): $label"
        echo "$label rc=$rc" >> "$FAILLOG"
    fi
    return 0
}
for i in $(seq "${START_YEAR}" "${END_YEAR}")
do
    LOGFILE="logs/wehoop_wnba_raw_logfile_${i}.log"
    TMPLOG=$(mktemp "/tmp/wehoop_wnba_raw_logfile_${i}.XXXXXX.log")
    echo "=== Processing season $i ==="
    # Tee inside the block writes to /tmp (untracked) so the `git pull` calls
    # don't trip over their own log output being written to a tracked file.
    {
        git pull >> /dev/null
        git config --local user.email "action@github.com"
        git config --local user.name "Github Action"
        run_scraper schedules    $PY python/espn_wnba_01_schedules_scrape.py    -s $i -e $i -r $RESCRAPE
        run_scraper pbp          $PY python/espn_wnba_02_pbp_scrape.py          -s $i -e $i -r $RESCRAPE
        run_scraper team_rosters $PY python/espn_wnba_08_team_rosters_scrape.py -s $i -e $i -r $RESCRAPE
        run_scraper player_stats $PY python/espn_wnba_06_player_stats_scrape.py -s $i -e $i -r $RESCRAPE
        run_scraper player_core  $PY python/espn_wnba_09_player_core_scrape.py  -s $i -e $i -r $RESCRAPE
        run_scraper team_stats   $PY python/espn_wnba_07_team_stats_scrape.py   -s $i -e $i -r $RESCRAPE
        run_scraper standings    $PY python/espn_wnba_03_standings_scrape.py    -s $i -e $i -r $RESCRAPE
        run_scraper game_rosters $PY python/espn_wnba_04_game_rosters_scrape.py -s $i -e $i -r $RESCRAPE
        run_scraper officials    $PY python/espn_wnba_10_officials_scrape.py    -s $i -e $i -r $RESCRAPE
        sdv_commit_push "WNBA Raw Update (Start: $i End: $i)" wnba || PUSH_RC=1
    } 2>&1 | tee "$TMPLOG"

    # Block is finished and pushed; tee has closed $TMPLOG. Keep a local copy
    # under logs/ (gitignored since 66c07f883 -- run logs are no longer
    # committed, so there is no log commit/push here).
    cp "$TMPLOG" "$LOGFILE"
    rm -f "$TMPLOG"
done

# Everything that could scrape has scraped, and every partial result is
# committed and pushed -- only now do we decide the exit code. A dead scraper
# must turn the run RED; a green run over silently-missing data is worse than
# an obvious failure.
if [ -s "$FAILLOG" ]; then
    echo ""
    echo "=================================================="
    echo "SCRAPER FAILURES (data for these is NOT up to date)"
    cat "$FAILLOG"
    echo "=================================================="
    exit 1
fi
echo "All scrapers OK."

# A rejected push is a FAILED run, not a green one. Release assets upload on a
# separate path and can succeed while the repo mirror is left stale.
if [ "${PUSH_RC:-0}" != "0" ]; then
  echo "::error ::At least one commit failed to reach origin; the repo mirror is stale."
  exit 1
fi
