# **wehoop-wnba-raw** <a href='https://wehoop.sportsdataverse.org/'><img alt="wehoop hex logo" src='https://raw.githubusercontent.com/sportsdataverse/wehoop/main/logo.png' align="right" width="20%" min-width="100px"/></a>

**Raw ESPN WNBA data: one JSON file per game plus schedules, rosters, standings and season statistics, saved daily in season and built into tables by `wehoop-wnba-data`.**

<!-- badges: start -->

[![tests](https://img.shields.io/github/actions/workflow/status/sportsdataverse/wehoop-wnba-raw/tests.yml?branch=main&label=tests&logo=github&style=for-the-badge)](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/tests.yml?query=branch%3Amain)
[![orphan scripts](https://img.shields.io/github/actions/workflow/status/sportsdataverse/wehoop-wnba-raw/orphan_scripts.yml?branch=main&label=orphan%20scripts&logo=github&style=for-the-badge)](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/orphan_scripts.yml?query=branch%3Amain)
[![License: CC BY 4.0](https://img.shields.io/badge/License-CC%20BY%204.0-blue.svg?style=for-the-badge)](https://github.com/sportsdataverse/wehoop-wnba-raw/blob/main/LICENSE)
[![Contributors](https://img.shields.io/github/contributors/sportsdataverse/wehoop-wnba-raw?style=for-the-badge)](https://github.com/sportsdataverse/wehoop-wnba-raw/graphs/contributors)
[![GitHub stars](https://img.shields.io/github/stars/sportsdataverse/wehoop-wnba-raw?logo=github&style=for-the-badge)](https://github.com/sportsdataverse/wehoop-wnba-raw)
[![X Follow](https://img.shields.io/twitter/follow/SportsDataverse?color=blue&label=%40SportsDataverse&logo=x&style=for-the-badge)](https://x.com/SportsDataverse)

<!-- badges: end -->

## **wehoop ESPN WNBA workflow diagram**

This repository scrapes ESPN and stores what it returns, one JSON file per game.
[`wehoop-wnba-data`](https://github.com/sportsdataverse/wehoop-wnba-data) compiles those files into one table per season and publishes them as
GitHub releases on [`sportsdataverse-data`](https://github.com/sportsdataverse/sportsdataverse-data/releases).

```mermaid
  graph LR;
    A[wehoop-wnba-raw]-->B[wehoop-wnba-data];
    B[wehoop-wnba-data]-->C1[espn_wnba_schedules];
    B[wehoop-wnba-data]-->C2[espn_wnba_pbp];
    B[wehoop-wnba-data]-->C3[espn_wnba_team_boxscores];
    B[wehoop-wnba-data]-->C4[espn_wnba_player_boxscores];
    B[wehoop-wnba-data]-->C5[espn_wnba_rosters];
    B[wehoop-wnba-data]-->C6[espn_wnba_game_rosters];
    B[wehoop-wnba-data]-->C7[espn_wnba_player_core];
    B[wehoop-wnba-data]-->C8[espn_wnba_player_season_stats];
    B[wehoop-wnba-data]-->C9[espn_wnba_team_season_stats];
    B[wehoop-wnba-data]-->C10[espn_wnba_standings];
    B[wehoop-wnba-data]-->C11[espn_wnba_officials];
    B[wehoop-wnba-data]-->C12[espn_wnba_shots];
    B[wehoop-wnba-data]-->C13[espn_wnba_draft];
    B[wehoop-wnba-data]-->C14[wnba_crosswalk];
```

```mermaid
flowchart TB;
    subgraph A[wehoop-wnba-raw];
        direction TB;
        A0[scripts/daily_wnba_scraper.sh]-->A1[python/espn_wnba_01_schedules_scrape.py];
        A1[python/espn_wnba_01_schedules_scrape.py]-->A2[python/espn_wnba_02_pbp_scrape.py];
        A2[python/espn_wnba_02_pbp_scrape.py]-->A3[python/espn_wnba_03_standings_scrape.py];
        A3[python/espn_wnba_03_standings_scrape.py]-->A4[python/espn_wnba_04_game_rosters_scrape.py];
        A4[python/espn_wnba_04_game_rosters_scrape.py]-->A5[python/espn_wnba_05_draft_scrape.py];
        A5[python/espn_wnba_05_draft_scrape.py]-->A6[python/espn_wnba_06_player_stats_scrape.py];
        A6[python/espn_wnba_06_player_stats_scrape.py]-->A7[python/espn_wnba_07_team_stats_scrape.py];
        A7[python/espn_wnba_07_team_stats_scrape.py]-->A8[python/espn_wnba_08_team_rosters_scrape.py];
        A8[python/espn_wnba_08_team_rosters_scrape.py]-->A9[python/espn_wnba_09_player_core_scrape.py];
        A9[python/espn_wnba_09_player_core_scrape.py]-->A10[python/espn_wnba_10_officials_scrape.py];
    end;

    subgraph B[wehoop-wnba-data];
        direction TB;
        B0[scripts/daily_wnba_data_processor.sh]-->B1[python/espn_wnba_01_pbp_creation.py];
        B1[python/espn_wnba_01_pbp_creation.py]-->B2[python/espn_wnba_02_team_box_creation.py];
        B2[python/espn_wnba_02_team_box_creation.py]-->B3[python/espn_wnba_03_player_box_creation.py];
        B3[python/espn_wnba_03_player_box_creation.py]-->B4[python/espn_wnba_04_rosters_creation.py];
        B4[python/espn_wnba_04_rosters_creation.py]-->B5[python/espn_wnba_05_player_season_stats_creation.py];
        B5[python/espn_wnba_05_player_season_stats_creation.py]-->B6[python/espn_wnba_06_team_season_stats_creation.py];
        B6[python/espn_wnba_06_team_season_stats_creation.py]-->B7[python/espn_wnba_07_standings_creation.py];
        B7[python/espn_wnba_07_standings_creation.py]-->B8[python/espn_wnba_08_draft_creation.py];
        B8[python/espn_wnba_08_draft_creation.py]-->B9[python/espn_wnba_09_game_rosters_creation.py];
        B9[python/espn_wnba_09_game_rosters_creation.py]-->B10[python/espn_wnba_10_officials_creation.py];
        B10[python/espn_wnba_10_officials_creation.py]-->B11[python/espn_wnba_11_team_crosswalk_creation.py];
        B11[python/espn_wnba_11_team_crosswalk_creation.py]-->B12[python/espn_wnba_12_schedule_crosswalk_creation.py];
        B12[python/espn_wnba_12_schedule_crosswalk_creation.py]-->B13[python/espn_wnba_13_player_crosswalk_creation.py];
        B13[python/espn_wnba_13_player_crosswalk_creation.py]-->B14[python/espn_wnba_14_schedules_creation.py];
        B14[python/espn_wnba_14_schedules_creation.py]-->B15[python/espn_wnba_15_shots_creation.py];
        B15[python/espn_wnba_15_shots_creation.py]-->B16[python/espn_wnba_16_player_core_creation.py];
    end;

    subgraph C[sportsdataverse-data Releases];
        direction TB;
        C1[espn_wnba_schedules];
        C2[espn_wnba_pbp];
        C3[espn_wnba_team_boxscores];
        C4[espn_wnba_player_boxscores];
        C5[espn_wnba_rosters];
        C6[espn_wnba_game_rosters];
        C7[espn_wnba_player_core];
        C8[espn_wnba_player_season_stats];
        C9[espn_wnba_team_season_stats];
        C10[espn_wnba_standings];
        C11[espn_wnba_officials];
        C12[espn_wnba_shots];
        C13[espn_wnba_draft];
        C14[wnba_crosswalk];
    end;

    A-->B;
    B-->C;
```

`scripts/daily_wnba_scraper.sh` and `scripts/daily_wnba_data_processor.sh` are the
daily drivers (the `00` role); stage numbers are intended build order, not run order.
`scripts/annual_wnba_draft_scraper.sh` covers the mid-April draft the daily cron window misses.

## **What it produces**

The files are committed here. This repository publishes no releases. A season is the calendar year it is played in.
Schedules start in 1997; the other files start when ESPN's own coverage does.

| Folder or file | What it holds |
|---|---|
| `wnba/wnba_schedule_master.parquet` | Every season's schedule in one table: regular-season and playoff games only |
| `wnba/schedules/` | One schedule per season, as `parquet` and `rds` |
| `wnba/json/raw/` | Each game as ESPN returned it, one file per game id |
| `wnba/json/final/` | Each game after cleaning: play-by-play, box scores and game details. The build reads these |
| `wnba/game_rosters/` | Who was on each roster, by game |
| `wnba/team_rosters/` | Team rosters, by season. ESPN always sends the current roster, so each file is the roster on the day it was fetched |
| `wnba/player_core/` | One file per player: name, position, size, birth date |
| `wnba/player_season_stats/` | Season statistics by player |
| `wnba/team_stats/` | Season statistics by team |
| `wnba/standings/` | Standings, by season |
| `wnba/officials/` | The officials who worked each game |
| `wnba/draft/` | Draft picks, by year |

## **Usage**

### **Use the data**

Most people want the finished tables, not these files. [`wehoop`](https://wehoop.sportsdataverse.org/) loads them in R, and
[`sportsdataverse`](https://py.sportsdataverse.org/) loads them in Python. To read one stored game yourself:

```python
import requests

base = "https://raw.githubusercontent.com/sportsdataverse/wehoop-wnba-raw/main"
game = requests.get(f"{base}/wnba/json/final/401918311.json").json()
```

Other game ids are in `wnba/wnba_schedule_master.parquet`.

### **Run the scrapers**

| Command | What it does |
|---|---|
| `bash scripts/daily_wnba_scraper.sh` | Scrapes every dataset but the draft for the current season, commits and **pushes** |
| `bash scripts/daily_wnba_scraper.sh -s 2026 -e 2026 -r false` | The same for a range of seasons, skipping files already saved |
| `bash scripts/daily_wnba_scraper.sh --print-season` | Prints the seasons it would scrape, and stops |
| `bash scripts/annual_wnba_draft_scraper.sh -s 2026 -e 2026` | Scrapes the draft, once a year after draft night in April |

- **Reprocess or recreate:** `-r true`, the default, asks ESPN for every file again. `-r false` skips files already saved, so use it to resume a run that stopped. A game counts as saved once its file is in `wnba/json/final/`: if a run died while writing one, delete that file first, and if only the raw file is missing, delete the final one to fetch both. It also keeps the saved schedule and never fetches a missing one: if games were added or a season has no schedule file, fetch its schedule first with `uv run python python/espn_wnba_01_schedules_scrape.py -s 2026 -e 2026 -r true`.
- **Rosters:** ESPN ignores the season you ask for, so don't run a past season with `-r true` unless you mean to replace its saved rosters with today's.
- **Player statistics** take their player ids from the published player box score release, so a player new to it appears only after that release is rebuilt. Seasons before 2002 have none there, so their ids come from ESPN's own season statistics.
- **One dataset at a time:** each numbered script in `python/` takes the same `-s`, `-e` and `-r` options and doesn't commit.
- **A push to `main` that changes `wnba/` starts the data build** through `wehoop_wnba_data_trigger.yml`. Draft files start their own build, through `wehoop_wnba_draft_trigger.yml`.

## **Repository layout**

<!-- BEGIN GENERATED: layout -->

```
wehoop-wnba-raw/
├── logs/   # per-run logs (gitignored where large)
├── ops/   # cron definitions and runbooks
│   └── oneoff/
├── python/   # Python pipeline stages, numbered in build order
│   ├── espn_wnba_01_schedules_scrape.py
│   ├── espn_wnba_02_pbp_scrape.py
│   ├── espn_wnba_03_standings_scrape.py
│   ├── espn_wnba_04_game_rosters_scrape.py
│   ├── espn_wnba_05_draft_scrape.py
│   ├── espn_wnba_06_player_stats_scrape.py
│   ├── espn_wnba_07_team_stats_scrape.py
│   ├── espn_wnba_08_team_rosters_scrape.py
│   ├── espn_wnba_09_player_core_scrape.py
│   └── espn_wnba_10_officials_scrape.py
├── scripts/   # bash drivers (the daily/weekly entry points)
│   ├── _venv.sh
│   ├── annual_wnba_draft_scraper.sh
│   └── daily_wnba_scraper.sh
├── tests/   # test suite
│   ├── test_cli_contract.py
│   ├── test_payload_schemas.py
│   ├── test_persist_guard.py
│   ├── test_schedule_master.py
│   └── test_scripts_importable.py
└── wnba/
    ├── draft/
    ├── game_rosters/
    ├── json/
    ├── officials/
    ├── player_core/
    ├── player_season_stats/
    ├── schedules/
    ├── standings/
    └── … 2 more
```

<!-- END GENERATED: layout -->

## **Reports & explainers**

<!-- BEGIN GENERATED: reports -->

| Report | What it is | Last updated |
|---|---|---|
| _none yet_ | — | — |

<!-- END GENERATED: reports -->

## **Automation & status**

<!-- BEGIN GENERATED: status -->

| workflow | schedule | last run |
|---|---|---|
| [![daily_wnba_raw.yml](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/daily_wnba_raw.yml/badge.svg)](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/daily_wnba_raw.yml) | days 1-12 06:30 UTC in May-Oct | 2026-08-12 |
| [![orphan_scripts.yml](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/orphan_scripts.yml/badge.svg)](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/orphan_scripts.yml) | on push / PR / dispatch | 2026-08-24 |
| [![wehoop_wnba_data_trigger.yml](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/wehoop_wnba_data_trigger.yml/badge.svg)](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/wehoop_wnba_data_trigger.yml) | on push / dispatch | 2026-08-31 |
| [![wehoop_wnba_draft_trigger.yml](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/wehoop_wnba_draft_trigger.yml/badge.svg)](https://github.com/sportsdataverse/wehoop-wnba-raw/actions/workflows/wehoop_wnba_draft_trigger.yml) | on push / dispatch | 2026-05-11 |

<!-- END GENERATED: status -->

## **Consumers**

The packages that read what this repo produces:

- **R:** [wehoop](https://wehoop.sportsdataverse.org): docs at <https://wehoop.sportsdataverse.org>
- **Python:** [`sportsdataverse.wnba`](https://github.com/sportsdataverse/sportsdataverse-py): docs at <https://py.sportsdataverse.org>

Related repositories:

- [wehoop-wbb-raw repository (source: ESPN)](https://github.com/sportsdataverse/wehoop-wbb-raw)
- [wehoop-wbb-data repository (source: ESPN)](https://github.com/sportsdataverse/wehoop-wbb-data)
- [wehoop-wnba-data repository (source: ESPN)](https://github.com/sportsdataverse/wehoop-wnba-data)
- [wehoop-wnba-stats-raw repository (source: WNBA Stats)](https://github.com/sportsdataverse/wehoop-wnba-stats-raw)
- [wehoop-wnba-stats-data repository (source: WNBA Stats)](https://github.com/sportsdataverse/wehoop-wnba-stats-data)
- [ncaa-wbb-hoops-raw repository (source: stats.ncaa.org)](https://github.com/sportsdataverse/ncaa-wbb-hoops-raw)
- [ncaa-wbb-hoops-data repository (source: stats.ncaa.org)](https://github.com/sportsdataverse/ncaa-wbb-hoops-data)

## **Stage inventory**

Every numbered pipeline stage in `python/` (auto-listed; run subsets with the `scripts/*.sh` drivers by number or name):

- `python/espn_wnba_01_schedules_scrape.py`
- `python/espn_wnba_02_pbp_scrape.py`
- `python/espn_wnba_03_standings_scrape.py`
- `python/espn_wnba_04_game_rosters_scrape.py`
- `python/espn_wnba_05_draft_scrape.py`
- `python/espn_wnba_06_player_stats_scrape.py`
- `python/espn_wnba_07_team_stats_scrape.py`
- `python/espn_wnba_08_team_rosters_scrape.py`
- `python/espn_wnba_09_player_core_scrape.py`
- `python/espn_wnba_10_officials_scrape.py`

## **Maintainer setup**

- **Python 3 with [uv](https://docs.astral.sh/uv/).** These are the checks `tests.yml` runs:

  ```sh
  uv sync --frozen --dev
  uv run pytest -q -m "not archive"
  uv run ruff check python tests
  ```

- **Secrets (names only):** `SDV_GH_TOKEN` lets the trigger workflow start the build in [`wehoop-wnba-data`](https://github.com/sportsdataverse/wehoop-wnba-data).
- Contributions are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) has the commit and pull request rules; run the checks above instead of its R package steps.

## **The SportsDataverse**

`wehoop-wnba-raw` is part of the [SportsDataverse](https://sportsdataverse.org/), a set of
open-source packages for sports data. It stores the raw ESPN data behind the WNBA tables that `wehoop` and the Python package load.

| Package | Sport / Scope |
|---|---|
| [**cfbfastR**](https://cfbfastR.sportsdataverse.org/) | College football |
| [**hoopR**](https://hoopR.sportsdataverse.org/) | Men's basketball (NBA and NCAA) |
| [**wehoop**](https://wehoop.sportsdataverse.org/) | Women's basketball (WNBA and NCAA) |
| [**fastRhockey**](https://fastRhockey.sportsdataverse.org/) | Hockey (NHL and PWHL) |
| [**baseballr**](https://billpetti.github.io/baseballr/) | Baseball (MLB, MiLB, NCAA) |
| [**softballR**](https://github.com/sportsdataverse/softballR) | College softball |
| [**oddsapiR**](https://oddsapiR.sportsdataverse.org/) | Sports betting odds |
| [**recruitR**](https://recruitR.sportsdataverse.org/) | College football recruiting |
| [**usfootballR**](https://usfootballR.sportsdataverse.org/) | US soccer |
| [**cfbseedR**](https://cfbseedR.sportsdataverse.org/) · [**cfb4th**](https://cfb4th.sportsdataverse.org/) | CFB playoff simulation · fourth-down decisions |
| [**cfbplotR**](https://cfbplotR.sportsdataverse.org/) · [**sdvplotR**](https://sdvplotR.sportsdataverse.org/) · [**sportyR**](https://sportyR.sportsdataverse.org/) | Logos, colors, tables · playing surfaces |
| [**sportsdataverse-R**](https://r.sportsdataverse.org/) | Umbrella R metapackage |
| [**sportsdataverse-py**](https://py.sportsdataverse.org/) · [**sportsdataverse.js**](https://js.sportsdataverse.org/) | Python and Node.js |

See the full ecosystem at [sportsdataverse.org](https://sportsdataverse.org/).

## **Follow [wehoop](https://x.com/wehoop) and the [SportsDataverse](https://x.com/SportsDataverse) on X and star this repo**

[![X Follow](https://img.shields.io/twitter/follow/wehoop?color=blue&label=%40wehoop&logo=x&style=for-the-badge)](https://x.com/wehoop)
[![X Follow](https://img.shields.io/twitter/follow/SportsDataverse?color=blue&label=%40SportsDataverse&logo=x&style=for-the-badge)](https://x.com/SportsDataverse)

[![GitHub stars](https://img.shields.io/github/stars/sportsdataverse/wehoop-wnba-raw.svg?color=eee&logo=github&style=for-the-badge&label=Star%20wehoop--wnba--raw&maxAge=2592000)](https://github.com/sportsdataverse/wehoop-wnba-raw)

## **Our Authors**

- [Saiem Gilani](https://x.com/saiemgilani)
  <a href="https://x.com/saiemgilani" target="blank"><img src="https://img.shields.io/twitter/follow/saiemgilani?color=blue&label=%40saiemgilani&logo=x&style=for-the-badge" alt="@saiemgilani" /></a>
  <a href="https://github.com/saiemgilani" target="blank"><img src="https://img.shields.io/github/followers/saiemgilani?color=eee&logo=Github&style=for-the-badge" alt="@saiemgilani" /></a>

- [Geoffery Hutchinson](https://x.com/hutchngo)
  <a href="https://x.com/hutchngo" target="blank"><img src="https://img.shields.io/twitter/follow/hutchngo?color=blue&label=%40hutchngo&logo=x&style=for-the-badge" alt="@hutchngo" /></a>
  <a href="https://github.com/hutchngo" target="blank"><img src="https://img.shields.io/github/followers/hutchngo?color=eee&logo=Github&style=for-the-badge" alt="@hutchngo" /></a>

## **Code of Conduct**

This project has a [Code of Conduct](CODE_OF_CONDUCT.md). By contributing, you agree to follow it.

## **Citations**

To cite this data in publications, please use:

```bibtex
@misc{wehoop_wnba_raw,
  author = {Gilani, Saiem and Hutchinson, Geoffery},
  title = {wehoop-wnba-raw: raw ESPN WNBA data for the SportsDataverse},
  url = {https://github.com/sportsdataverse/wehoop-wnba-raw},
  year = {2023}
}
```

## **License**

The data in this repository and its releases is licensed under the [Creative Commons Attribution 4.0 International license (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/); see [LICENSE](LICENSE). You may share and adapt SportsDataverse's part of it for any purpose, including commercially, as long as you give credit. Suggested credit: "Data: SportsDataverse (sportsdataverse.org), CC BY 4.0."

The license covers SportsDataverse's rights in the data: how it was collected, cleaned, joined and modeled. It doesn't grant rights a source holds itself, such as league or team names and logos or a provider's own terms, and it doesn't cover betting lines or odds that appear in the data.

How this applies to private research, commercial use and upstream providers' terms: see [DATA-USE.md](https://github.com/sportsdataverse/sportsdataverse-data/blob/main/DATA-USE.md).
