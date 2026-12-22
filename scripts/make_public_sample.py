#!/usr/bin/env python3
"""Turn a private tasting log into one that's safe to publish.

    python scripts/make_public_sample.py data/private/tastings.csv data/sample/tastings.csv

Works from an allowlist: a column that isn't named here can't leak. That leaves out
where and with whom you drank it, and your inventory. Dates are cut to the first of
the month (or of the year with --dates year). Tasting notes are left out unless you
add --include-notes, so read them first.
"""
import argparse, csv, re

from load_raw import TASTINGS, pick, read_rows
from pathlib import Path

PUBLIC = ["tasting_id", "producer", "varietal", "vintage", "wine_name", "country", "region",
          "sub_region", "cost", "tasted_on", "buy_again", "rating", "est_retail", "method"]
OPTIONAL = ["tasting_notes"]


def blur_date(value, keep):
    m = re.fullmatch(r"(\d{1,2})/(\d{1,2})/(\d{2,4})", value or "")
    if not m:
        return ""
    return f"{m[1]}/1/{m[3]}" if keep == "month" else f"1/1/{m[3]}"


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("source", type=Path)
    p.add_argument("target", type=Path)
    p.add_argument("--dates", choices=["month", "year"], default="month")
    p.add_argument("--remove", action="append", default=[], metavar="TEXT",
                   help="text to cut from wine names, such as a shop or a person; repeatable")
    p.add_argument("--include-notes", action="store_true", help="publish tasting notes too")
    a = p.parse_args()
    columns = PUBLIC + (OPTIONAL if a.include_notes else [])

    rows = pick(*read_rows(a.source), TASTINGS, ["producer", "varietal", "wine_name", "rating"], a.source)
    with open(a.target, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, columns, extrasaction="ignore", lineterminator="\n")
        w.writeheader()
        for i, r in enumerate(rows, 1):
            r["tasting_id"] = r["tasting_id"] or f"T{i:04d}"
            r["tasted_on"] = blur_date(r["tasted_on"], a.dates)
            for text in a.remove:
                r["wine_name"] = (r["wine_name"] or "").replace(text, "")
            w.writerow(r)
    print(f"{a.target}: {len(rows)} rows. Read it through before you commit it.")


if __name__ == "__main__":
    main()
