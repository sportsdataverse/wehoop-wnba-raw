"""Scrape ESPN WNBA per-game officials.

Output: ``wnba/officials/json/{game_id}.json`` -- raw ESPN response. The
downstream R parser in ``wehoop-wnba-data`` reads these JSONs to build
the per-game tidy officials frame (one row per official-game).

Game ids are sourced from the season's schedule parquet
(``wnba/schedules/parquet/wnba_schedule_{year}.parquet``). If the parquet
is missing, falls back to a fresh ``sdv.wnba.espn_wnba_schedule`` call.

Requirements:
    Depends on the ``espn_wnba_game_officials`` helper in ``sportsdataverse-py``
    (sportsdataverse/wnba/wnba_game_officials.py). The repo's
    ``requirements.txt`` should pin a version of sportsdataverse-py that exports
    it; until that release lands, install sdv-py from source
    (``pip install -e <path>/sdv-py``).
"""

from __future__ import annotations

import argparse
import concurrent.futures
import gc
import logging
import sys
import time
from pathlib import Path
from typing import Any

import pandas as pd
import sportsdataverse as sdv
from scrape_common.outcomes import finish_step
from sportsdataverse.errors import NoDataError
from sportsdataverse.scrape.espn.persist import write_payload

# The module is not re-exported from ``sportsdataverse.wnba``, so we import the
# function directly from its module to avoid relying on the top-level surface.
from sportsdataverse.wnba.wnba_game_officials import espn_wnba_game_officials
from tqdm import tqdm

logging.basicConfig(
    level=logging.INFO,
    filename="wehoop_wnba_raw_officials_logfile.txt",
)
logger = logging.getLogger(__name__)

PATH_TO_OUTPUT = "wnba/officials/json"
PATH_TO_SCHEDULES = "wnba/schedules/parquet"
MAX_THREADS = 8


def fetch_game_ids_for_season(season: int) -> list[int]:
    """Pull every completed game id ESPN exposes for a given WNBA season.

    Reads from the season's schedule parquet first (the canonical source
    used by every other per-game scraper in this repo). Falls back to a
    fresh ``espn_wnba_schedule`` call when the parquet is missing.
    """
    schedule_path = Path(f"{PATH_TO_SCHEDULES}/wnba_schedule_{season}.parquet")
    if schedule_path.exists():
        df = pd.read_parquet(schedule_path)
        if "status_type_completed" in df.columns:
            df = df[df["status_type_completed"] == True]  # noqa: E712
        ids = pd.to_numeric(df["game_id"], errors="coerce").dropna().astype(int)
        return sorted(ids.unique().tolist())

    logger.warning(f"No schedule parquet at {schedule_path}; falling back to espn_wnba_schedule()")
    sched = sdv.wnba.espn_wnba_schedule(season=season)
    if hasattr(sched, "to_pandas"):
        sched = sched.to_pandas()
    if "status_type_completed" in sched.columns:
        sched = sched[sched["status_type_completed"] == True]  # noqa: E712
    ids = pd.to_numeric(sched["game_id"], errors="coerce").dropna().astype(int)
    return sorted(ids.unique().tolist())


def download_officials_batch(
    season: int,
    game_ids: list[int],
    output_dir: Path,
    rerun_existing: bool,
    cores: int,
) -> list[str]:
    outcomes: list[str] = []
    threads = min(cores, max(1, len(game_ids)))
    with concurrent.futures.ThreadPoolExecutor(max_workers=threads) as executor:
        futs = {executor.submit(download_officials, gid, output_dir, rerun_existing): gid for gid in game_ids}
        for fut in tqdm(
            concurrent.futures.as_completed(futs),
            total=len(futs),
            desc=f"WNBA officials {season}",
        ):
            outcomes.append(fut.result())
    return outcomes


def download_officials(game_id: int, output_dir: Path, rerun_existing: bool) -> str:
    out_path = Path(output_dir) / f"{game_id}.json"
    if out_path.exists() and not rerun_existing:
        return f"skip {game_id}"
    try:
        raw: dict[str, Any] = espn_wnba_game_officials(game_id=int(game_id), raw=True)
        if not write_payload(out_path, raw, indent=0):
            logger.warning(f"refused error/empty payload: {out_path}")
            return f"refused {out_path.stem}"
        return f"ok {game_id}"
    except NoDataError:
        return f"no_data {game_id}"
    except Exception as e:
        # Per-game tolerance: 404s (officials missing for some games),
        # schema drift, and transient ESPN failures must NOT abort the run.
        logger.warning(f"game_id={game_id} failed: {e!r}")
        return f"err {game_id}: {e}"


def scrape_season(season: int, cores: int, rerun_existing: bool, base_output_dir: str) -> list[str]:
    output_dir = Path(base_output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)
    outcomes: list[str] = []
    game_ids = fetch_game_ids_for_season(season)
    logger.info(f"season={season} games={len(game_ids)}")
    if not game_ids:
        logger.info(f"No game ids for {season}; skipping")
        return outcomes
    t0 = time.time()
    outcomes += download_officials_batch(season, game_ids, output_dir, rerun_existing, cores)
    t1 = time.time()
    logger.info(f"{(t1 - t0) / 60:.2f} minutes to download {len(game_ids)} officials payloads for {season}.")
    return outcomes


def main() -> int:
    if args.start_year < 2002:
        start_year = 2002
    else:
        start_year = args.start_year
    end_year = args.end_year if args.end_year is not None else start_year
    cores = args.cores if args.cores is not None else MAX_THREADS
    base_output_dir = args.output_dir or PATH_TO_OUTPUT
    rerun_existing = args.rerun_existing or args.force

    outcomes: list[str] = []
    for season in range(start_year, end_year + 1):
        outcomes += scrape_season(season, cores, rerun_existing, base_output_dir)

    gc.collect()
    return finish_step("officials", outcomes)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--start_year",
        "--start-year",
        "-s",
        dest="start_year",
        type=int,
        required=True,
        help="Start year of WNBA officials scrape (YYYY), e.g. 2025",
    )
    parser.add_argument(
        "--end_year",
        "--end-year",
        "-e",
        dest="end_year",
        type=int,
        help="End year of WNBA officials scrape (YYYY)",
    )
    parser.add_argument(
        "--cores",
        "--workers",
        "-c",
        dest="cores",
        type=int,
        default=MAX_THREADS,
        help="Concurrent worker threads (default 8).",
    )
    parser.add_argument(
        "--output-dir",
        "--output_dir",
        dest="output_dir",
        type=str,
        default=None,
        help=f"Override base output directory (default {PATH_TO_OUTPUT}).",
    )
    parser.add_argument(
        "--rerun_existing",
        "-r",
        nargs="?",
        const=True,
        default=False,
        type=lambda v: str(v).lower() in ("true", "1", "yes", "y", "t"),
        help="Re-scrape officials even when the output file already exists. Accepts a true/false value (e.g. `-r true`) for compat with the legacy umbrella workflow; bare `-r` defaults to True.",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Alias for --rerun_existing.",
    )
    args = parser.parse_args()

    sys.exit(main())
