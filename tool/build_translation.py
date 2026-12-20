"""Builds assets/quran/somali_yacob.db: the Somali translation of the meanings
of the Quran by Abdullah Hasan Yaqoub (QuranEnc.com, V1.0.27), unchanged, and
which Ad-Duri ayah each Hafs ayah is in.

The translation counts the ayat as Hafs does (6236); Ad-Duri counts 6217. The
two texts are aligned word by word per surah (as tool/build_differences.py
does), and an Ad-Duri ayah is given every Hafs ayah that has words in it.

Run from the project folder, after tool/build_quran_db.py:
    python -I tool/build_translation.py
"""
from __future__ import annotations

import difflib
import hashlib
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tool"))
from build_differences import key, words  # noqa: E402

SRC = ROOT / "data_source" / "quranenc_somali_yacob" / "somali_yacob.sqlite"
SHA = "f76874f09973ccbcda34d51b4b01e8c195378423acf102751940c3f9fb3a3295"
VERSION = "V1.0.27"
OUT = ROOT / "assets" / "quran" / "somali_yacob.db"
DOORI = ROOT / "assets" / "quran" / "doori.db"
HAFS = ROOT / "assets" / "quran" / "hafs.db"


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    if hashlib.sha256(SRC.read_bytes()).hexdigest() != SHA:
        print("the downloaded file is not the one checked")
        return 1
    src = sqlite3.connect(SRC)
    rows = src.execute(
        "SELECT sura, aya, translation, footnotes FROM translations ORDER BY id"
    ).fetchall()
    if len(rows) != 6236:
        print(len(rows), "rows, not 6236")
        return 1

    d, h = sqlite3.connect(DOORI), sqlite3.connect(HAFS)
    links = []  # (sura, doori_aya, hafs_aya)
    for sura in range(1, 115):
        a, b = words(d, sura, True), words(h, sura, False)
        m = difflib.SequenceMatcher(
            None, [key(w) for _, w in a], [key(w) for _, w in b], autojunk=False)
        pairs = set()
        for op, i1, i2, j1, j2 in m.get_opcodes():
            if i1 == i2:
                continue  # words only Hafs has (the basmala of Al-Fatihah)
            for k in range(j1, j2):
                i = i1 + min(k - j1, i2 - i1 - 1)
                pairs.add((a[i][0], b[k][0]))
        links += [(sura, da, ha) for da, ha in sorted(pairs)]
        counted = {da for da, _ in pairs}
        n = d.execute("SELECT COUNT(*) FROM ayahs WHERE sura = ?", (sura,)).fetchone()[0]
        if counted != set(range(1, n + 1)):
            print(f"surah {sura}: Ad-Duri ayat without a translation")
            return 1

    OUT.unlink(missing_ok=True)
    out = sqlite3.connect(OUT)
    out.executescript("""
        CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        CREATE TABLE translation(sura INTEGER NOT NULL, aya INTEGER NOT NULL,
          text TEXT NOT NULL, footnotes TEXT NOT NULL, PRIMARY KEY(sura, aya));
        CREATE TABLE doori(sura INTEGER NOT NULL, doori_aya INTEGER NOT NULL,
          hafs_aya INTEGER NOT NULL, PRIMARY KEY(sura, doori_aya, hafs_aya));
    """)
    out.executemany("INSERT INTO meta VALUES(?, ?)", [
        ("version", VERSION),
        ("translator", "Abdullah Hasan Yaqoub"),
        ("source", "QuranEnc.com"),
    ])
    out.executemany("INSERT INTO translation VALUES(?, ?, ?, ?)",
                    [(s, a, t, f or "") for s, a, t, f in rows])
    out.executemany("INSERT INTO doori VALUES(?, ?, ?)", links)
    out.commit()
    out.execute("VACUUM")
    out.close()
    shown = {(s, ha) for s, _, ha in links}
    print(f"OK  {len(rows)} ayat, {len(links)} links to Ad-Duri "
          f"({6236 - len(shown)} Hafs ayat not under an Ad-Duri ayah)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
