# CLAUDE.md — wehoop-wnba-raw

Python scraper for ESPN WNBA. Commits raw per-game ESPN JSON to git; the paired
`wehoop-wnba-data` (R) reshapes it into release parquet/csv/rds consumed by the
`wehoop` R package's `load_wnba_*()` loaders.

Pipeline: `ESPN -> wehoop-wnba-raw [HERE] --push--> wehoop-wnba-data --release--> sportsdataverse-data --> wehoop`.

## Commands (verified)

Driven by `scripts/daily_wnba_scraper.sh` (getopts `-s -e -r`; loops seasons,
commits + pushes). Scrapers take `--start_year/-s`, `--end_year/-e`,
`--rescrape/-r`. Seasons are integer years.

Scrapers are stage-numbered `espn_wnba_NN_{name}_scrape.py` — the NN semantics
are canonical across the ESPN raw repos (01 schedules, 02 pbp, 03 standings,
04 game_rosters, 05 draft, 06 player_stats, 07 team_stats, 08 team_rosters,
09 player_core; 10 officials is a WNBA extra).

```sh
bash scripts/daily_wnba_scraper.sh -s 2025 -e 2025 -r false   # full daily flow
bash scripts/daily_wnba_scraper.sh --print-season   # resolved season + flags, no scrape
python3 python/espn_wnba_01_schedules_scrape.py -s 2025 -e 2025 -r false
python3 python/espn_wnba_02_pbp_scrape.py       -s 2025 -e 2025 -r false   # per-game PBP JSON
# also: 03_standings / 04_game_rosters / 06_player_stats / 07_team_stats /
#       08_team_rosters / 09_player_core / 10_officials  (same -s -e -r flags)
python3 python/espn_wnba_05_draft_scrape.py     -s 2025 -e 2025 [-r]   # annual; own trigger (NOT in daily flow)
```

`-r true` re-scrapes games already on disk; `-r false` skips them. Dependencies
live in `pyproject.toml` + `uv.lock` (there is no `requirements.txt`);
`sportsdataverse` is pinned to git `main` via `[tool.uv.sources]`. Scrapers call
`sdv.wnba.espn_wnba_*(..., raw=True)` — fix ESPN parsing in `sportsdataverse-py`, not here.

## Outputs (committed to git, under `wnba/`)

- `wnba/schedules/{rds,csv,parquet}/wnba_schedule_{year}.{ext}`
- `wnba/json/final/{game_id}.json` — clean payload consumed by `wehoop-wnba-data`
- `wnba/json/raw/{game_id}.json` — raw ESPN response (forensics); `wnba/errors/` — failed games
- `wnba/{team_rosters,player_season_stats,team_stats,standings}/json/...` (season-keyed)
- `wnba/player_core/json/{athlete_id}.json` — athlete identity/bio (athlete-keyed, deduped across seasons)
- `wnba/draft/json/{season}.json` (annual)
- `wnba/{game_rosters,officials}/json/{game_id}.json` (per-game)

## CI

- The daily run is the **droplet crontab** (`30 6 * 5-10 *` ->
  `scripts/daily_wnba_scraper.sh`), not GitHub Actions.
  `.github/workflows/daily_wnba_raw.yml` is `workflow_dispatch`-only on `ubuntu-latest` (inputs
  `start_year`/`end_year`/`rescrape`): runs all daily scrapers then one
  `git add wnba/` + commit + push. Never re-add a `schedule:` to it — that makes
  a second producer racing the crontab. Draft is excluded — it has its own pipeline.
- `.github/workflows/wehoop_wnba_data_trigger.yml` — on push to `wnba/**`
  (excluding `wnba/draft/**`), fires `repository_dispatch` event-type
  `daily_wnba_data` at `sportsdataverse/wehoop-wnba-data`.
- `.github/workflows/wehoop_wnba_draft_trigger.yml` — on push to
  `wnba/draft/json/**`, fires event-type `annual_wnba_draft` at the same data repo.

## Gotchas

- **A failed fetch fails its step.** The per-key workers in steps 03 to 10 return `ok`, `skip`,
  `no_data` (HTTP 404, an answer), `refused` (an error body `write_payload` would not save) or
  `err <cause>`. Collect those strings and end `main()` with `return finish_step(step, outcomes)`,
  called through `sys.exit(main())`: it runs after the last season, so everything fetched is saved
  and committed, and one `err` or `refused` makes the step exit 1. Dropping `fut.result()` made a
  403 on every request look like a quiet day.
  The crontab run then exits 1 too, but its log is not committed, so no workflow sees it (hoopR-nba-raw's
  `scrape_health.yml` reads a pushed log).
- Daily commit subject `"WNBA Raw Updated (Start: $i End: $i)"` is load-bearing —
  the data repo regex-extracts the years from `Start:`/`End:`. Don't restyle it.
- Draft is split off its own trigger so a draft push doesn't fire the daily data pipeline. Keep them separate.
- `-raw` commits raw per-game JSON to git intentionally (the SDV pattern); the tree is large by design.
- Never add AI co-author trailers to commits. Use Conventional Commits (`feat(scrape):`, `fix(scrape):`, `ci:`).
