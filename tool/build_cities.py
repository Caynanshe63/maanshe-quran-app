"""Write assets/prayer/cities.txt, the places offered for the prayer times.

Source: GeoNames cities15000.zip and countryInfo.txt (geonames.org, CC BY 4.0)
in data_source/geonames/. All places of the Horn of Africa in the source, and
elsewhere those with 50 000 people or more, and capitals.

  #Country
  Name<TAB>latitude<TAB>longitude<TAB>other names (Horn of Africa)
"""
import io
import re
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "data_source" / "geonames"
HORN = {"SO", "DJ", "ET", "ER", "KE"}

names = {}
for line in (SRC / "countryInfo.txt").read_text("utf-8").splitlines():
    if line and not line.startswith("#"):
        f = line.split("\t")
        names[f[0]] = f[4]

by_country = {}
with zipfile.ZipFile(SRC / "cities15000.zip") as z:
    rows = io.TextIOWrapper(z.open("cities15000.txt"), "utf-8")
    for row in rows:
        f = row.rstrip("\n").split("\t")
        code, kind, people = f[8], f[7], int(f[14])
        if kind in ("PPLX", "PPLH", "PPLQ", "PPLW"):
            continue  # a part of a town, or no longer there
        if code not in HORN and people < 50000 and kind != "PPLC":
            continue
        other = []
        if code in HORN:
            other = sorted({a for a in f[3].split(",") if re.fullmatch(r"[A-Z][a-z][A-Za-z' -]+", a)} - {f[1], f[2]})
        if f[2] != f[1]:
            other.insert(0, f[2])
        by_country.setdefault(code, []).append((f[1], f"{float(f[4]):.3f}", f"{float(f[5]):.3f}", ", ".join(other)))

out = []
for code in sorted(by_country, key=lambda c: names[c]):
    out.append("#" + names[code])
    for c in sorted(by_country[code]):
        out.append("\t".join(c).rstrip("\t"))
(ROOT / "assets" / "prayer" / "cities.txt").write_text("\n".join(out) + "\n", "utf-8", newline="\n")
print(len(out) - len(by_country), "places,", len(by_country), "countries")
