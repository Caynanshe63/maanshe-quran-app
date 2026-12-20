"""Copies the Somali hadith of HadeethEnc.com, unchanged, to
assets/hadith/hadeethenc_so.db (the so.sqlite inside the downloaded zip).

    python -I tool/build_hadith.py
"""
from __future__ import annotations

import hashlib
import sqlite3
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "data_source" / "hadeethenc_so" / "hadeethenc_so.zip"
ZIP_SHA = "ef64bee4cf8e2e82b9bb6b8599b97e548db713a9fe527c2ed0eafcc42e3eef75"
DB_SHA = "8bfe168188378d19f8aeb816530f0b071471f0087825f4ec0bddc899ff877228"
OUT = ROOT / "assets" / "hadith" / "hadeethenc_so.db"


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    if hashlib.sha256(SRC.read_bytes()).hexdigest() != ZIP_SHA:
        print("the downloaded zip is not the one checked")
        return 1
    data = zipfile.ZipFile(SRC).read("so.sqlite")
    if hashlib.sha256(data).hexdigest() != DB_SHA:
        print("so.sqlite is not the one checked")
        return 1
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(data)
    db = sqlite3.connect(OUT)
    n = db.execute("SELECT COUNT(*) FROM hadeeths").fetchone()[0]
    c = db.execute("SELECT COUNT(*) FROM categories").fetchone()[0]
    db.close()
    print(f"OK  {n} hadith, {c} categories")
    return 0


if __name__ == "__main__":
    sys.exit(main())
