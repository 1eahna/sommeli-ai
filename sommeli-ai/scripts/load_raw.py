#!/usr/bin/env python3
"""Land the tasting log and grape guide in DuckDB's `raw` schema, as text.

    python scripts/load_raw.py                          # public sample
    python scripts/load_raw.py --data-dir data/private  # your own data

Each folder needs tastings.csv and grape_guide.csv (or grape_guide.xlsx).
No cleaning happens here: dbt does that, where it can be tested.
Columns that aren't listed below (such as where you drank it) are never loaded.
"""
import argparse, csv, os
from datetime import datetime, timezone
from pathlib import Path

import duckdb

TASTINGS = {
    "tasting_id": ["tasting_id"],
    "producer": ["producer"],
    "varietal": ["varietal", "type / varietal"],
    "vintage": ["vintage"],
    "wine_name": ["wine_name", "name"],
    "country": ["country"],
    "region": ["region"],
    "sub_region": ["sub_region", "sub-region"],
    "cost": ["cost", "cost ($)"],
    "tasted_on": ["tasted_on", "date"],
    "buy_again": ["buy_again", "buy again?"],
    "rating": ["rating", "my rating (1-5)"],
    "tasting_notes": ["tasting_notes", "my tasting notes", "buying and tasting notes"],
    "est_retail": ["est_retail", "est. retail ($)"],
    "method": ["method"],
}
GUIDE = {
    "grape": ["grape", "grape variety"],
    "wine_type": ["wine_type", "type"],
    "aromatic_character": ["aromatic_character", "aromatic character"],
    "style": ["style"],
    "body": ["body"],
    "acidity": ["acidity"],
    "tannin": ["tannin"],
    "sweetness": ["sweetness"],
    "flavors": ["flavors", "flavours & aromas"],
}


def read_rows(path: Path):
    if path.suffix == ".xlsx":
        import openpyxl
        sheet = openpyxl.load_workbook(path, read_only=True, data_only=True).worksheets[0]
        rows = [["" if c is None else str(c) for c in r] for r in sheet.iter_rows(values_only=True)]
    else:
        with open(path, newline="", encoding="utf-8-sig") as f:
            rows = list(csv.reader(f))
    if not rows:
        raise SystemExit(f"{path} is empty")
    return rows[0], rows[1:]


def pick(header, rows, spec, required, path):
    """Map whatever headers the file uses onto our column names."""
    index = {h.strip().lower(): i for i, h in enumerate(header)}
    where = {col: next((index[n] for n in names if n in index), None) for col, names in spec.items()}
    missing = [c for c in required if where[c] is None]
    if missing:
        raise SystemExit(f"{path} is missing required columns: {', '.join(missing)}")
    out = []
    for r in rows:
        # Spreadsheets often export hundreds of empty rows holding only an unticked checkbox
        if all(c.strip() in ("", "FALSE") for c in r):
            continue
        out.append({c: (r[i].strip() or None) if i is not None and i < len(r) else None
                    for c, i in where.items()})
    return out


def load(con, table, columns, rows, source):
    loaded_at = datetime.now(timezone.utc).replace(tzinfo=None)
    cols = list(columns)
    ddl = ", ".join(f'"{c}" varchar' for c in cols)
    con.execute(f"create or replace table raw.{table} "
                f"(_row_number integer, {ddl}, _source_file varchar, _loaded_at timestamp)")
    marks = ", ".join("?" * (len(cols) + 3))
    con.executemany(f"insert into raw.{table} values ({marks})",
                    [[i, *[r[c] for c in cols], source, loaded_at] for i, r in enumerate(rows, 1)])
    print(f"raw.{table}: {len(rows)} rows from {source}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--data-dir", type=Path, default=Path("data/sample"))
    p.add_argument("--db", default=os.environ.get("WINE_DB", "wine.duckdb"))
    a = p.parse_args()

    t_path = a.data_dir / "tastings.csv"
    g_path = next((a.data_dir / n for n in ("grape_guide.csv", "grape_guide.xlsx")
                   if (a.data_dir / n).exists()), a.data_dir / "grape_guide.csv")
    for path in (t_path, g_path):
        if not path.exists():
            raise SystemExit(f"Can't find {path}")

    tastings = pick(*read_rows(t_path), TASTINGS, ["producer", "varietal", "wine_name", "rating"], t_path)
    if any(r["tasting_id"] is None for r in tastings):
        print("note: some rows have no tasting_id, so they get one from their row position. "
              "Add a tasting_id column to keep IDs stable when rows move.")
        for i, r in enumerate(tastings, 1):
            r["tasting_id"] = r["tasting_id"] or f"row-{i:04d}"
    guide = pick(*read_rows(g_path), GUIDE, ["grape", "wine_type", "flavors"], g_path)

    with duckdb.connect(a.db) as con:
        con.execute("create schema if not exists raw")
        load(con, "tastings", TASTINGS, tastings, t_path.name)
        load(con, "grape_guide", GUIDE, guide, g_path.name)


if __name__ == "__main__":
    main()
