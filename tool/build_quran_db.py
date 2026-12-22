"""Build the Quran databases from the official KFGQPC data:
assets/quran/quran.db (As-Susi, the default) and assets/quran/hafs.db (Hafs).

Source: King Fahd Glorious Quran Printing Complex, "KFGQPC Soosi Uthmanic Data"
v0.9/1.0 (data_source/kfgqpc_soosi/SoosiData09.json). The Quran text is copied
byte-for-byte; this script only validates it, splits it into the mushaf's
15 lines (the source marks line breaks with a double space) and adds a
normalised search column. Nothing is typed by hand.

Hafs: "KFGQPC Hafs Uthmanic Data" v0.18 (data_source/kfgqpc_hafs/), from the
same mirror; identical from GitHub raw and jsDelivr.

Run:  python -I tool/build_quran_db.py          (As-Susi)
      python -I tool/build_quran_db.py hafs     (Hafs)
"""
import hashlib
import json
import re
import sqlite3
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RIWAYAT = {
    "soosi": dict(
        src=ROOT / "data_source" / "kfgqpc_soosi" / "SoosiData09.json",
        out=ROOT / "assets" / "quran" / "quran.db",
        sha="81af638398efa88308803c06a961d7019daf2e87e822b8acae24df05a82aa81b",
        ayat=6217,
        source="KFGQPC Soosi Uthmanic Data v0.9 (update 1.0), King Fahd Glorious Quran Printing Complex",
        narration="As-Susi from Abu Amr (رواية السوسي عن أبي عمرو)",
        count="KFGQPC numbering for Abu Amr (6217 ayat; Al-Baqarah = 285)",
        pdf_pages=True,
        line_breaks=True,
    ),
    "hafs": dict(
        src=ROOT / "data_source" / "kfgqpc_hafs" / "hafsData_v18.json",
        out=ROOT / "assets" / "quran" / "hafs.db",
        sha="5d8bb91726e482839d0057633cb1973031e4d706fa9604eea5e08892f20ba140",
        ayat=6236,
        source="KFGQPC Hafs Uthmanic Data v0.18 (update 10.0), King Fahd Glorious Quran Printing Complex",
        narration="Hafs from Asim (رواية حفص عن عاصم)",
        count="Kufan count (6236 ayat; Al-Baqarah = 286)",
        pdf_pages=False,
        # The data has no line breaks inside a page (no ayah goes on to the
        # next page, so the content of every page is exact). The app lets the
        # words of a page flow; see mushaf_lines below.
        line_breaks=False,
    ),
    "doori": dict(
        src=ROOT / "data_source" / "kfgqpc_doori" / "DooriData_v09.json",
        out=ROOT / "assets" / "quran" / "doori.db",
        sha="169b949d6cedd93ddb21728c16057d5ac7faf673ac10e0f213bb5dec1dc90d7d",
        ayat=6217,
        source="KFGQPC Doori Uthmanic Data v0.9 (update 1.0), King Fahd Glorious Quran Printing Complex",
        narration="Ad-Duri from Abu Amr (رواية الدوري عن أبي عمرو)",
        count="KFGQPC numbering for Abu Amr (6217 ayat; Al-Baqarah = 285)",
        # Same pages and lines as As-Susi (checked), so the PDF start pages hold.
        pdf_pages=True,
        # Only the 5 ayat that go on to the next page mark that break (two
        # spaces); other line breaks are not in the data. Pages flow.
        line_breaks=False,
        # The data's juz 11 and 26 begin where the mushaf has no juz sign:
        # 9:93 and 45:32. The sign (۞) is at 9:95, "ya'tadhirun", and juz 26
        # begins with Surah Al-Ahqaf, as the juz are known. Juz 7 begins
        # where it does in the Hafs mushaf, at "latajidanna" (5:84 here, 5:82
        # in Hafs), not at the sign (5:85): the user asked for the juz of
        # both riwayat to begin at the same words.
        juz_starts={7: (5, 84), 11: (9, 95), 26: (46, 1)},
    ),
}
R = RIWAYAT[sys.argv[1] if len(sys.argv) > 1 else "soosi"]
SRC, OUT, EXPECTED_SHA256 = R["src"], R["out"], R["sha"]
LINES_PER_PAGE = 15
TOTAL_PAGES = 604

# Simple Arabic + English names (from the Maanshe Quran web app, whose surah
# start pages were derived from the As-Susi PDF). Start pages are re-checked
# against the KFGQPC data below.
SEED = ROOT / "lib" / "data" / "surah_seed.dart"

errors: list[str] = []


def fail(msg: str) -> None:
    errors.append(msg)


# ---------------------------------------------------------------- normalise
# MUST stay identical to normalizeArabic() in lib/data/arabic.dart
_MARKS = re.compile("[ؐ-ًؚ-ٰٟۖ-ۭـ࣓-ࣿ]")
_DIGITS = re.compile("[٠-٩۰-۹0-9]")
_ALEFS = re.compile("[آأإٱٲٳ]")


def normalize(s: str) -> str:
    s = s.replace(" ", " ")
    s = _DIGITS.sub("", s)
    s = _MARKS.sub("", s)
    s = _ALEFS.sub("ا", s)
    s = s.replace("ؤ", "و").replace("ئ", "ي")
    s = s.replace("ى", "ي").replace("ة", "ه")
    # alif and hamza are dropped entirely: Uthmani spelling (dagger alif,
    # As-Susi's dropped hamza) differs from everyday spelling there.
    s = s.replace("ا", "").replace("ء", "")
    return re.sub(r"\s+", " ", s).strip()


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    raw = SRC.read_bytes()
    sha = hashlib.sha256(raw).hexdigest()
    if sha != EXPECTED_SHA256:
        fail(f"source sha256 {sha} != expected {EXPECTED_SHA256}")
    rows = json.loads(raw.decode("utf-8-sig"))
    # The Hafs data says "sora" where the As-Susi data says "sura".
    for r in rows:
        if "sora" in r:
            r["sura_no"] = r.pop("sora")
        for k in [k for k in r if k.startswith("sora_")]:
            r["sura_" + k[5:]] = r.pop(k)

    # ------------------------------------------------------------ order checks
    if len(rows) != R["ayat"]:
        fail(f"expected {R['ayat']} ayat, got {len(rows)}")
    prev_s, prev_a = 0, 0
    for r in rows:
        s, a = r["sura_no"], r["aya_no"]
        if s == prev_s and a != prev_a + 1:
            fail(f"ayah order break at {s}:{a}")
        if s != prev_s and (s != prev_s + 1 or a != 1):
            fail(f"surah order break at {s}:{a}")
        if not r["aya_text"].strip():
            fail(f"empty text {s}:{a}")
        prev_s, prev_a = s, a
    if prev_s != 114:
        fail("last surah is not 114")

    # ------------------------------------------------------------ pages/lines
    lines: dict[tuple[int, int], list[str]] = defaultdict(list)
    line_ayat: dict[tuple[int, int], list[tuple[int, int]]] = defaultdict(list)
    ayahs = []
    for r in rows:
        pages = [int(x) for x in re.split(r"\D+", str(r["page"])) if x]
        p0, p1 = pages[0], pages[-1]
        ls, le = r["line_start"], r["line_end"]
        text = r["aya_text"].strip()
        segs = re.split(r" {2,}", text)
        if p0 == p1:
            span = [(p0, ln) for ln in range(ls, le + 1)]
        else:
            if p1 != p0 + 1:
                fail(f"{r['sura_no']}:{r['aya_no']} spans pages {pages}")
            span = [(p0, ln) for ln in range(ls, LINES_PER_PAGE + 1)] + [
                (p1, ln) for ln in range(1, le + 1)
            ]
        if not R["line_breaks"]:
            # An ayah going on to the next page is split where the data
            # marks it, one part on each page.
            if p0 != p1:
                if len(segs) != 2:
                    fail(f"{r['sura_no']}:{r['aya_no']} spans pages {pages} but has {len(segs)} parts")
                    continue
                span = [(p0, ls), (p1, 1)]
            else:
                segs = [text]
                span = span[:1]
        elif len(segs) != len(span):
            fail(f"{r['sura_no']}:{r['aya_no']} has {len(segs)} segments for {len(span)} lines")
            continue
        for key, seg in zip(span, segs):
            lines[key].append(seg.strip())
            line_ayat[key].append((r["sura_no"], r["aya_no"]))
        ayahs.append(
            dict(
                id=r["id"], sura=r["sura_no"], aya=r["aya_no"], juz=r["jozz"],
                page=p0, page_end=p1, line_start=ls, line_end=le,
                text=" ".join(s.strip() for s in segs),
                search=" " + normalize(text) + " ",
            )
        )

    for juz, start in R.get("juz_starts", {}).items():
        first = next(i for i, a in enumerate(ayahs) if (a["sura"], a["aya"]) == start)
        for i, a in enumerate(ayahs):
            if a["juz"] in (juz - 1, juz):
                a["juz"] = juz if i >= first else juz - 1

    # first ayah of every surah -> its start page and line
    starts = {a["sura"]: a for a in ayahs if a["aya"] == 1}
    if len(starts) != 114:
        fail("could not find aya 1 of every surah")

    # surah names
    seed = re.findall(r"\((\d+), '([^']+)', \"([^\"]+)\", (\d+)\)", SEED.read_text("utf-8"))
    if len(seed) != 114:
        fail(f"seed has {len(seed)} surahs")
    uth_names = {r["sura_no"]: r["sura_name_ar"] for r in rows}
    surahs = []
    for num, ar, en, page in seed:
        num, page = int(num), int(page)
        st = starts[num]
        if R["pdf_pages"] and st["page"] != page:
            fail(f"surah {num}: PDF start page {page} != KFGQPC {st['page']}")
        count = sum(1 for a in ayahs if a["sura"] == num)
        surahs.append(dict(number=num, name_ar=ar, name_en=en, name_uthmani=uth_names[num],
                           page=st["page"], ayah_count=count))

    # basmala text, taken verbatim from An-Naml 27:30 (... وَإِنَّهُۥ بِسۡمِ ...)
    naml30 = next(a for a in ayahs if a["sura"] == 27 and a["aya"] == 30)["text"]
    i = naml30.find("بِسۡمِ")
    basmala = re.sub(r"[\s ]*[٠-٩]+$", "", naml30[i:]).strip() if i >= 0 else ""
    if not basmala.startswith("بِسۡمِ") or not normalize(basmala) == "بسم لله لرحمن لرحيم":
        fail(f"basmala extraction failed: {basmala!r} / {normalize(basmala)!r}")

    # ------------------------------------------------- header lines (title/basmala)
    headers: dict[tuple[int, int], tuple[str, int]] = {}
    for num, st in starts.items():
        p, ln = st["page"], st["line_start"]
        # Hafs counts the basmala of Al-Fatihah as its first ayah.
        own = num == 1 and not R["pdf_pages"]
        wanted = ["title"] if num == 9 or own else ["title", "basmala"]
        slots = []
        for k in range(len(wanted), 0, -1):
            pp, ll = p, ln - k
            if ll < 1:  # header pushed to the bottom of the previous page
                pp, ll = p - 1, LINES_PER_PAGE + ll
            slots.append((pp, ll))
        for kind, key in zip(wanted, slots):
            if key in lines or key in headers:
                fail(f"surah {num}: header line {key} is already used")
            headers[key] = (kind, num)

    # every page: lines must be contiguous with no unexplained gaps
    for p in range(1, TOTAL_PAGES + 1 if R["line_breaks"] else 1):
        used = sorted(ln for (pp, ln) in list(lines) + list(headers) if pp == p)
        if not used:
            fail(f"page {p} is empty")
            continue
        expected = list(range(used[0], used[-1] + 1))
        if used != expected:
            fail(f"page {p}: lines {used} have gaps")
        if p > 2 and (used[0] != 1 or used[-1] != LINES_PER_PAGE):
            fail(f"page {p}: lines {used[0]}..{used[-1]} (expected 1..15)")

    if errors:
        print(f"{len(errors)} problem(s):")
        for e in errors[:60]:
            print("  -", e)
        return 1

    # ------------------------------------------------------------ write db
    OUT.parent.mkdir(parents=True, exist_ok=True)
    if OUT.exists():
        OUT.unlink()
    db = sqlite3.connect(OUT)
    db.executescript(
        """
        CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        CREATE TABLE surahs(number INTEGER PRIMARY KEY, name_ar TEXT NOT NULL,
          name_en TEXT NOT NULL, name_uthmani TEXT NOT NULL, page INTEGER NOT NULL,
          ayah_count INTEGER NOT NULL);
        CREATE TABLE ayahs(id INTEGER PRIMARY KEY, sura INTEGER NOT NULL, aya INTEGER NOT NULL,
          juz INTEGER NOT NULL, page INTEGER NOT NULL, page_end INTEGER NOT NULL,
          line_start INTEGER NOT NULL, line_end INTEGER NOT NULL,
          text TEXT NOT NULL, search TEXT NOT NULL, UNIQUE(sura, aya));
        CREATE INDEX idx_ayahs_page ON ayahs(page);
        CREATE TABLE mushaf_lines(page INTEGER NOT NULL, line INTEGER NOT NULL,
          kind TEXT NOT NULL,          -- ayah | title | basmala
          sura INTEGER NOT NULL,       -- surah of the first ayah on the line / header's surah
          aya INTEGER NOT NULL,        -- first ayah on the line (0 for headers)
          text TEXT NOT NULL,
          PRIMARY KEY(page, line));
        """
    )
    db.executemany("INSERT INTO meta VALUES(?,?)", [
        ("source", R["source"]),
        ("narration", R["narration"]),
        ("ayah_count_system", R["count"]),
        ("source_sha256", sha),
        ("basmala", basmala),
    ] + ([] if R["line_breaks"] else [("line_breaks", "flowing")]))
    db.executemany("INSERT INTO surahs VALUES(:number,:name_ar,:name_en,:name_uthmani,:page,:ayah_count)", surahs)
    db.executemany(
        "INSERT INTO ayahs VALUES(:id,:sura,:aya,:juz,:page,:page_end,:line_start,:line_end,:text,:search)",
        ayahs,
    )
    ml = []
    if R["line_breaks"]:
        for (p, ln), segs in lines.items():
            s, a = line_ayat[(p, ln)][0]
            ml.append((p, ln, "ayah", s, a, " ".join(segs)))
        for (p, ln), (kind, num) in headers.items():
            ml.append((p, ln, kind, num, 0, basmala if kind == "basmala" else uth_names[num]))
    else:
        # One row per ayah, ordered by its first line; "line" is then
        # 10 x the printed line, plus the place among ayat starting there.
        k = defaultdict(int)
        for (p, ln), segs in sorted(lines.items()):
            for seg, (s, a) in zip(segs, line_ayat[(p, ln)]):
                if k[(p, ln)] > 8:
                    fail(f"too many ayat start on {(p, ln)}")
                ml.append((p, ln * 10 + 1 + k[(p, ln)], "ayah", s, a, seg))
                k[(p, ln)] += 1
        for (p, ln), (kind, num) in headers.items():
            ml.append((p, ln * 10, kind, num, 0, basmala if kind == "basmala" else uth_names[num]))
    db.executemany("INSERT INTO mushaf_lines VALUES(?,?,?,?,?,?)", sorted(ml))
    db.commit()
    db.execute("VACUUM")
    db.close()

    print(f"OK  source sha256 {sha}")
    print(f"    {len(surahs)} surahs, {len(ayahs)} ayat, {len(ml)} mushaf lines on {TOTAL_PAGES} pages")
    if R["pdf_pages"]:
        print(f"    all 114 surah start pages match the As-Susi PDF mapping")
    print(f"    basmala (from 27:30): {basmala}")
    print(f"    wrote {OUT} ({OUT.stat().st_size:,} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
