# sommeli-ai

A small dbt project that turns a personal wine log into a palate profile: what you like, what you
don't, and which grapes to try next. It runs on your laptop with DuckDB, so there's no warehouse
account to set up.

The repo ships with a real tasting log of 220 wines, candid tasting notes included. Where and
with whom they were drunk, and the exact dates, have been removed.

## Quick start

You need Python. The project is tested on 3.13.

```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python scripts/load_raw.py
dbt build --profiles-dir .
```

One warning is expected: `buy_again_matches_rating` lists wines whose "buy again" answer
disagrees with their rating.

Then look at a result:

```bash
dbt show --profiles-dir . --inline "select grape, score from {{ ref('grape_scores') }} where not is_tried order by score desc" --limit 10
```

## Use your own wines

1. Copy `data/template/tastings.csv` and `data/sample/grape_guide.csv` into `data/private/`.
   Git ignores everything in that folder.
2. Replace the example row with your wines. Only `producer`, `varietal`, `wine_name` and `rating`
   columns are required, and a cell can be empty. Ratings run from 1 (hated) to 5 (loved).
3. Give every row its own `tasting_id` and never reuse one.
4. Load it and build:

```bash
python scripts/load_raw.py --data-dir data/private
dbt build --profiles-dir .
```

`seeds/tasting_corrections.csv` holds fixes for the sample log. Swap in your own.

## How it fits together

```
CSV ─► raw ─► staging ─► intermediate ─► core ─► marts
```

| Layer | What happens |
|---|---|
| `raw` | Text exactly as logged, landed by `scripts/load_raw.py` |
| `staging` | Types, dates, prices and country names cleaned up |
| `intermediate` | Corrections applied, labels matched to grapes, blends split by share |
| `core` | `fct_tastings`, `dim_wine`, `dim_grape`, `bridge_wine_grape` |
| `marts` | `palate_weights`, `grape_affinity`, `method_affinity`, `grape_scores` |

`fct_tastings` has one row per wine per tasting. A blend has several grapes, so
`bridge_wine_grape` carries each grape's share. Multiply by `share` and a wine still counts once.

## How scoring works

- **Structure:** each grape character and style gets `n / (n + 5) × (its average − overall average)`,
  so a few bottles can't dominate.
- **Flavor:** a flavor's share among wines rated 4–5, minus its share among wines rated 1–2.
- **Score:** three times the structure weights, plus a flavor score capped at ±2.

The constants are in `dbt_project.yml`. Setting `legacy_scoring: true` counts one grape per wine
and skips corrections, to match the Python script this project replaced:

```bash
dbt build --profiles-dir . --vars '{legacy_scoring: true}'
```

## Known limits

- Labels like "Red Blend" name no grape, so those wines don't affect grape scores.
- Where a label lists grapes without percentages, the split is assumed equal and flagged in
  `share_is_assumed`.
- The sample grape guide is a simplified, general description of each grape. Regions and
  producers vary a lot.
- It scores grapes, not winemaking. Check `method_affinity` for natural and skin-contact wines.

## Publishing your own log

`scripts/make_public_sample.py` keeps only an approved list of columns and cuts dates to the month.
Tasting notes stay out unless you add `--include-notes`.
Read the result before committing it: regions and months together can still hint at a trip.
Use `--dates year` to hide more.

## License

MIT. See [LICENSE](LICENSE).
