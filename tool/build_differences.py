"""Find where the As-Susi and Hafs texts differ, word by word, and write the
places into assets/quran/hafs.db (table `differences`).

Both texts are the official KFGQPC data, unchanged. They are compared surah
by surah: the words are lined up (difflib) on a key that leaves out what is
only a difference of encoding or of recitation signs, not of the words:
- the alif of wasl, written with strokes and dots in the As-Susi data and as
  U+0671 in the Hafs data (the app shows both the same way);
- small signs above and below the line (stops, small letters of madd, the
  small meem), the maddah sign, the tatweel and the joiner;
- the order of the marks on a letter (Unicode NFD).
What remains are differences in letters, vowels, shadda and sukun: the
readings themselves (e.g. 2:9 يُخَٰدِعُونَ / يَخۡدَعُونَ, the dropped hamza of
As-Susi, his idgham kabir). Ayah numbers are not compared: the two count the
ayat differently.

Run after tool/build_quran_db.py and tool/build_quran_db.py hafs:
      python -I tool/build_differences.py
"""
import difflib
import re
import sqlite3
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOOSI = ROOT / "assets" / "quran" / "doori.db"  # Ad-Duri (Abu 'Amr)
HAFS = ROOT / "assets" / "quran" / "hafs.db"

# The same as showWasl() in lib/data/arabic.dart.
_WASL_DOTTED = re.compile("ا[َُِ][۪۬۟]")
_WASL_INNER = re.compile("َاَ|ِا(?:ِ|(?=[ء-ي]))")


def show_wasl(t: str) -> str:
    t = t.replace("ۤ", "")
    t = _WASL_DOTTED.sub("ٱ", t)
    return _WASL_INNER.sub(lambda m: m[0][0] + "ٱ", t)


_SIGNS = re.compile("[ۖ-۠ۢ-ۭٓـ‍]")
_NUMBER = re.compile("[٠-٩]")


def key(w: str) -> str:
    w = w.replace("ْ", "ۡ")  # sukun: one shape in each font
    # Imala (Ad-Duri: the sign below in place of the fatha, e.g. ٱلنّ۪اسِ) is
    # not listed as a difference, at the owner's request; taqlil (U+06ED, as in
    # لَيَطۡغۭيٰٓ) is left out by only_imala(): in Hafs U+06ED is the meem of iqlab.
    w = w.replace("\u06EA", "\u064E")
    return unicodedata.normalize("NFD", _SIGNS.sub("", w))


_MARK = re.compile("[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u200d]")


def clusters(t: str) -> list[tuple[str, str]]:
    """Letters with the marks on them (signs of pause and wasl left out)."""
    out: list[tuple[str, str]] = []
    for ch in t:
        if _MARK.match(ch):
            if out and not _SIGNS.match(ch) or ch in _BELOW:
                out[-1] = (out[-1][0], out[-1][1] + ch)
        else:
            out.append((ch, ""))
    return out


# Ad-Duri's signs that are not listed as differences, at the owner's request:
# U+06EA imala, U+06ED taqlil (bayna bayna), below a letter; U+06EC tasheel,
# a hamza read lightly (اَ۬لَآ for أَلَآ).
_BELOW = "\u06EA\u06ED\u06EC"
_TASHEEL = "\u06EC"
_HAMZA = ({"\u0627", "\u0623"}, {"\u0627", "\u0625"}, {"\u0648", "\u0624"},
          {"\u064A", "\u0626"}, {"\u0649", "\u0626"})


def only_imala(duri: str, hafs: str) -> bool:
    """True when the two differ only by those signs: imala or taqlil in place
    of Hafs' fatha or kasra (those words write ي for ى, and ا for إ), or
    tasheel on the letter that carries Hafs' hamza (with the alif that comes
    before it, ءَٰا۬نذَرۡتَهُمۡ)."""
    x, y = clusters(duri), clusters(hafs)
    if len(x) != len(y) and _TASHEEL in duri:
        # ءَالِهَةٗ: Ad-Duri writes the hamza and the alif after it as one, اَ۬
        y = clusters(hafs.replace("\u0621\u064E\u0627", "\u0623\u064E"))
    if not duri or len(x) != len(y) or not any(c in duri for c in _BELOW):
        return False
    tasheel = _TASHEEL in duri
    for (bx, mx), (by, my) in zip(x, y):
        mx, my = mx.replace("\u0652", "\u06E1"), my.replace("\u0652", "\u06E1")
        sign = next((c for c in _BELOW if c in mx and c not in my), None)
        if sign == _TASHEEL:
            if bx != by and {bx, by} not in _HAMZA:
                return False
            # the hamza's vowel is read lightly: written without it
            rest = sorted(mx.replace(sign, ""))
            if rest not in ([sorted(my), sorted(my + "\u0670")]
                            + [sorted(my.replace(v, "", 1)) for v in "\u064E\u064F\u0650"]):
                return False
        elif sign:
            if bx != by and {bx, by} not in ({"\u064A", "\u0649"}, {"\u0627", "\u0625"}):
                return False
            rest = sorted(mx.replace(sign, ""))
            if rest not in [sorted(my)] + [sorted(my.replace(v, "", 1)) for v in ("\u064E", "\u0650")]:
                return False
        elif bx != by and {bx, by} != {"\u064A", "\u0649"}:
            return False
        elif sorted(mx) != sorted(my) and not (
                tasheel and sorted(mx) == sorted(my + "\u0670")):
            return False
    return True


# A word that ends in a hamza (with its vowel).
_HAMZA_END = re.compile("[\u0621\u0623\u0624\u0625\u0626][\u064B-\u0652\u0670\u06EC]*$")


def words(db, sura: int, soosi: bool) -> list[tuple[int, str]]:
    out = []
    for aya, text in db.execute(
            "SELECT aya, text FROM ayahs WHERE sura = ? ORDER BY aya", (sura,)):
        if soosi:
            text = show_wasl(text)
        for w in re.split("[  ]+", text):
            # ayah numbers and the signs of hizb and prostration are not words
            if not w or _NUMBER.search(w) or w in ("۞", "۩"):
                continue
            out.append((aya, w))
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    s = sqlite3.connect(SOOSI)
    h = sqlite3.connect(HAFS)
    rows = []
    skipped = 0
    with_next = 0
    for sura in range(1, 115):
        a, b = words(s, sura, True), words(h, sura, False)
        if not a or not b:
            print(f"surah {sura} has no words")
            return 1
        m = difflib.SequenceMatcher(
            None, [key(w) for _, w in a], [key(w) for _, w in b], autojunk=False)
        for op, i1, i2, j1, j2 in m.get_opcodes():
            if op == "equal":
                continue
            if only_imala(" ".join(w for _, w in a[i1:i2]),
                          " ".join(w for _, w in b[j1:j2])):
                skipped += 1
                continue
            # Al-Fatihah: Hafs counts the basmala as its first ayah. Not a
            # difference of the words, at the owner's request.
            if sura == 1 and i1 == i2:
                continue
            duri = " ".join(w for _, w in a[i1:i2])
            hafs = " ".join(w for _, w in b[j1:j2])
            # Abu 'Amr leaves out a hamza where two meet (هَٰٓؤُلَآ إِن): the next
            # word, the same in both, is shown too, at the owner's request.
            if (duri and _HAMZA_END.search(hafs) and not _HAMZA_END.search(duri)
                    and i2 < len(a) and j2 < len(b)
                    and key(a[i2][1]) == key(b[j2][1])):
                duri += " " + a[i2][1]
                hafs += " " + b[j2][1]
                with_next += 1
            rows.append((
                sura,
                a[i1][0] if i1 < i2 else a[max(i1 - 1, 0)][0],
                duri,
                b[j1][0] if j1 < j2 else b[max(j1 - 1, 0)][0],
                hafs,
            ))
    # Every word of both texts is either the same or in a difference.
    h.executescript("""
        DROP TABLE IF EXISTS differences;
        CREATE TABLE differences(id INTEGER PRIMARY KEY, sura INTEGER NOT NULL,
          doori_aya INTEGER NOT NULL, doori TEXT NOT NULL,
          hafs_aya INTEGER NOT NULL, hafs TEXT NOT NULL);
        CREATE INDEX idx_differences_sura ON differences(sura);
    """)
    h.executemany(
        "INSERT INTO differences(sura, doori_aya, doori, hafs_aya, hafs) VALUES(?,?,?,?,?)",
        rows)
    h.commit()
    h.execute("VACUUM")
    h.close()
    per = {}
    for r in rows:
        per[r[0]] = per.get(r[0], 0) + 1
    print(f"    {skipped} places with only the imala, taqlil or tasheel sign left out")
    print(f"    {with_next} places shown with the next word")
    print(f"OK  {len(rows)} places differ in {len(per)} surahs "
          f"(Al-Fatihah {per.get(1, 0)}, Al-Baqarah {per.get(2, 0)})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
