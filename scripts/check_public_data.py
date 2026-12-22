#!/usr/bin/env python3
"""CI guard: fail if private data is tracked, or the sample has unexpected columns or exact dates."""
import csv, re, subprocess, sys

from make_public_sample import OPTIONAL, PUBLIC

problems = []
tracked = subprocess.run(["git", "ls-files"], capture_output=True, text=True, check=True).stdout.split("\n")
problems += [f"tracked but private: {f}" for f in tracked
             if (f.startswith("data/private/") and not f.endswith(".gitkeep")) or f.endswith((".duckdb", ".xlsx"))]
with open("data/sample/tastings.csv", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    problems += [f"column not on the public list: {c}" for c in reader.fieldnames if c not in PUBLIC + OPTIONAL]
    problems += [f"exact date in {r['tasting_id']}" for r in reader
                 if r["tasted_on"] and not re.fullmatch(r"\d{1,2}/1/\d{2,4}", r["tasted_on"])]
print("\n".join(problems) or "Public data check passed")
sys.exit(bool(problems))
