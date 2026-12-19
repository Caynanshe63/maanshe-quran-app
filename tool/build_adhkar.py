"""Build assets/adhkar/adhkar.json from data_source/hisn_almuslim/*.json.

Source: Hisn al-Muslim (Sa'id al-Qahtani), API of https://www.hisnmuslim.com
(https://www.hisnmuslim.com/api/ar/<chapter>.json). The wording is not edited
(except the vowel misprints listed in MISPRINTS); only the surrounding brackets are turned into separate parts.

The source quotes the Quran in the Hafs reading. Those passages are replaced
by the Ad-Duri text of assets/quran/doori.db, so the app has one reading.

Parts of an item: {"t": dhikr text} {"n": instruction / note} {"q": Quran text}
"""
import json
import re
import sqlite3
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "data_source" / "hisn_almuslim"
db = sqlite3.connect(ROOT / "assets/quran/doori.db")

# (id, English, Arabic, source chapters, item ids to leave out)
GROUPS = [
    ("morning", "Morning", "أذكار الصباح", [27], {97}),            # 97: evening only
    ("evening", "Evening", "أذكار المساء", [27], {93, 94, 95}),    # these: morning only
    ("after_salah", "After Salah", "أذكار بعد الصلاة", [25], set()),
    ("sleep", "Before sleep", "أذكار النوم", [28], set()),
    ("waking", "Waking up", "أذكار الاستيقاظ", [1], set()),
    ("wudu", "After Wudu", "بعد الوضوء", [9], set()),
    ("home", "Home", "المنزل", [10, 11], set()),
    ("masjid", "Adhan & Masjid", "الأذان والمسجد", [15, 12, 13, 14], set()),
    ("istikhara", "Istikharah", "الاستخارة", [26], set()),
    ("food", "Food", "الطعام", [69, 70], set()),
    ("travel", "Travel", "السفر", [95, 96, 97, 105], set()),
    ("worry", "Worry & distress", "الهم والكرب", [34, 35, 43], set()),
    ("money", "Debt & market", "الدَّين والسوق", [41, 98], set()),
    ("sick", "Visiting the sick", "عيادة المريض", [49], set()),
]
# The text itself says "seven times" while the REPEAT field says 1.
# 254, 255 and 258 are narrations about saying something many times.
REPEAT = {83: 7, 148: 7, 119: 3, 130: 3, 254: 1, 255: 1, 258: 1}
# Vowel misprints in the source file (wrong mark on one letter).
MISPRINTS = {"بِفَضْلِكِ": "بِفَضْلِكَ", "لاِ يَمُوتُ": "لاَ يَمُوتُ", "نَبَيِّنَا": "نَبِيِّنَا"}

MISPRINTS.update({"وَلَاَ": "وَلَا", "أَسْاَلُ": "أَسْأَلُ", "قَاَلَ:": "قَالَ:", "اِلْبَسْ": "الْبَسْ"})
# Directions before the dhikr, not words of it. Others stay: without them it
# would not be clear who says what.
LEADING = {20, 21, 23, 25, 74}


def bare(word):
    return re.sub(r"[^ء-ي]", "", word)


def swap(text, *pairs):
    """Replaces words, whatever the order of the vowel signs in the source."""
    for old, new in pairs:
        pattern = r"(?<![ء-ي])" + " ".join(
            "".join(c + r"[^ء-ي\s]*?" for c in w) + r"(?=[\s،:]|$)" for w in old.split())
        text, n = re.subn(pattern, new, text)
        assert n, old
    return text


# The book gives the words of the evening in notes; here they are put in place.
EVENING = {
    77: [("أصبحنا وأصبح", "أَمْسَيْنَا وَأَمْسَى"), ("هذا اليوم", "هَذِهِ اللَّيْلَةِ"), ("بعده", "بَعْدَهَا")],
    78: [("أصبحنا", "@"), ("أمسينا", "أَصْبَحْنَا"), ("@", "أَمْسَيْنَا"), ("النشور", "الْمَصِيرُ")],
    80: [("أصبحت", "أَمْسَيْتُ")],
    81: [("أصبح", "أَمْسَى")],
    89: [("أصبحنا وأصبح", "أَمْسَيْنَا وَأَمْسَى"), ("هذا اليوم", "هَذِهِ اللَّيْلَةِ"), ("فيه", "فِيهَا"), ("بعده", "بَعْدَهَا"),
         ("ونصره", "وَنَصْرَهَا"), ("ونوره", "وَنُورَهَا"), ("وبركته", "وَبَرَكَتَهَا"), ("وهداه", "وَهُدَاهَا")],
    90: [("أصبحنا", "أَمْسَيْنَا")],
}


def evening(item):
    """The evening words, compared with the note of the book."""
    (dhikr, note), = [(p["t"], n["n"]) for p, n in [parts(item, notes=True)]]
    if item["ID"] == 89:
        dhikr = re.sub(r":فَتْحَهُ", ": فَتْحَهَا", unicodedata.normalize("NFC", dhikr))
    text = swap(dhikr, *EVENING[item["ID"]])
    plain = lambda s: " ".join(re.sub(r"[^ء-ي ]", "", s).split())
    for said in re.findall(r"قال: ([^\]]*)", note):
        assert plain(said) in plain(text), (item["ID"], plain(said), plain(text))
    return [{"t": text}]


def ayat(sura, first, last=None):
    rows = db.execute("SELECT text FROM ayahs WHERE sura=? AND aya BETWEEN ? AND ? ORDER BY aya",
                      (sura, first, last or first)).fetchall()
    assert len(rows) == (last or first) - first + 1
    return " ".join(r[0] for r in rows)


def find(sura, words):
    """First ayah of a surah whose searchable text contains the words.
    (That column drops every alif, see normalize() in build_quran_db.py.)"""
    words = words.replace("ا", "")
    return db.execute("SELECT aya FROM ayahs WHERE sura=? AND search LIKE ? ORDER BY aya",
                      (sura, f"%{words}%")).fetchone()[0]


count = {s: n for s, n in db.execute("SELECT number, ayah_count FROM surahs")}
BASMALA = db.execute("SELECT value FROM meta WHERE key='basmala'").fetchone()[0]
KURSI = ayat(2, find(2, "الحي القيوم"))
QULS = [ayat(s, 1, count[s]) for s in (112, 113, 114)]


def piece(sura, words, start, stop=None):
    """Part of an ayah: from a word on, up to a stop sign."""
    text = ayat(sura, find(sura, words))
    ws = text.split(" ")
    first = next(i for i, w in enumerate(ws) if bare(w) == bare(start))
    text = " ".join(ws[first:]).lstrip("۞\xa0")
    return text[:text.index(stop)] if stop else text


zukhruf = find(43, "سخر لنا")
ride = ayat(43, zukhruf)
ride = ride[ride.index("سُبۡحَٰنَ"):] + " " + ayat(43, zukhruf + 1)
counsel = ayat(3, find(3, "وشاورهم في الامر"))
counsel = counsel[counsel.index("وَشَاوِرۡهُمۡ"):]
counsel = counsel[:counsel.index("\u06da")]  # up to the stop sign after "upon Allah"
QURAN = {
    74: [counsel],
    75: [KURSI], 71: [KURSI], 100: [KURSI],
    76: QULS, 70: QULS, 99: QULS,
    101: [ayat(2, count[2] - 1, count[2])],
    4: [ayat(3, find(3, "ان في خلق السموات"), count[3])],
    206: [ride], 207: [ride],
    50: [piece(23, "احسن الخلقين", "فَتَبَارَكَ")],
    135: [ayat(57, find(57, "هو الاول"))],
    235: [piece(2, "وفي الاخره حسنه", "رَبَّنَا")],
    236: [piece(2, "ان الصفا", "إِنَّ", "\u06d6")],
    110: [ayat(32, 1).split(" ")[0].split(" ")[0]],
}


def parts(item, notes=False):
    text = " ".join(item["ARABIC_TEXT"].replace("ـ", "").split())
    for wrong, right in MISPRINTS.items():
        text = text.replace(wrong, right)
    # Loose brackets around these two in the source.
    if item["ID"] == 5:
        text = text.replace("((الْحَمْدُ", "الْحَمْدُ").replace("قُوَّة...))", "قُوَّة...")
        text = f"(({text.strip(' .()') if text.startswith('(') else text}))"
    if item["ID"] == 114:
        text = "((" + re.sub(r"\(\(|\)\)(?= - )|\)\)(?= ?\])|[\[\]]", "", re.sub(r"(ثلاثاً|اتٍ)\)\)", r"\1)", text)).replace(" (يَ", " يَ").strip() + "))"
    quran = []

    def keep(s):
        quran.append(s)
        return f"\x01{len(quran) - 1}\x01"

    passages = iter(QURAN.get(item["ID"], []))
    text = re.sub(r"بسم الله الرحمن الرحيم(?=\s*﴿)", lambda m: keep(BASMALA), text)
    text = re.sub(r"﴿.*?﴾", lambda m: keep(next(passages)), text)
    assert next(passages, None) is None, item["ID"]
    assert "﴿" not in text and "﴾" not in text, item["ID"]

    if re.fullmatch(r"\([^()]*\)\s*\.?", text):
        text = "((" + text.strip(" .")[1:-1] + "))"
    split = re.split(r"\(\((.*?)\)\)(?!\))", text)
    out = []
    balanced = text.count("((") == len(split) // 2 and len(split) > 1
    if not balanced:
        split = ["", text.replace("((", "").replace("))", "")]
    for i, piece in enumerate(split):
        kind = "t" if i % 2 else "n"
        for j, sub in enumerate(piece.split("\x01")):
            if j % 2:
                out.append({"q": quran[int(sub)]})
                continue
            sub = sub.strip(" .,،")
            if kind == "n" and len(split) > 1:
                sub = sub.replace("))", "").strip(" -؟")
            if re.search(r"\w", sub):
                # the takbir before the travel dua is recited, not a note
                said = bare(sub).startswith("اللهأكبر") or bare(sub).startswith("بسماللهوالصلاة")
                told = re.match("(يبدأ|يقول ذلك)", re.sub("[^ء-ي ]", "", sub))
                out.append({"t" if said else "n" if told else kind: sub})
    if notes:
        return out
    if item["ID"] == 20:  # two narrations of one sentence
        out[2]["t"] = out[2]["t"].replace("] [", " ").strip("[]")
    if item["ID"] == 74:  # an ayah quoted as a proof
        assert "q" in out.pop()
    # How often, when, and other remarks after the dhikr are not shown: the
    # app counts by itself. (119: the remark has words to be said.)
    while "n" in out[-1] and item["ID"] != 119:
        out.pop()
    while "n" in out[0] and item["ID"] in LEADING:
        out.pop(0)
    return out


result = []
for gid, en, ar, chapters, skip in GROUPS:
    items = []
    for ch in chapters:
        (title, rows), = json.loads((SRC / f"{ch}.json").read_text("utf-8-sig")).items()
        for r in rows:
            if r["ID"] not in skip:
                items.append({"id": r["ID"], "repeat": REPEAT.get(r["ID"], r["REPEAT"]),
                              "title": title if len(chapters) > 1 else "",
                              "parts": evening(r) if gid == "evening" and r["ID"] in EVENING else parts(r)})
    result.append({"id": gid, "en": en, "ar": ar, "items": items})

out = ROOT / "assets/adhkar/adhkar.json"
out.parent.mkdir(exist_ok=True)
out.write_text(json.dumps(result, ensure_ascii=False, indent=1), "utf-8", newline="\n")
print(len(result), "groups,", sum(len(g["items"]) for g in result), "items")

# --- The dua of the day (assets/adhkar/daily.json) ---
# Only duas that fit any day. Quran: (surah, words in the ayah, first word of
# the dua or "" for the whole ayah, number of ayat), cut out of quran.db
# without changing a letter. Where the dua follows "say:" that word is kept
# (its ending is joined to the next letter in this reading).
DAILY_QURAN = [
    (2, "وفي الاخره حسنه", "ربنا", 1), (3, "لا تزغ", "", 1), (3, "ربنا اننا امنا", "ربنا", 1),
    (3, "واسرافنا", "ربنا", 1), (3, "سمعنا مناديا", "", 1), (7, "ظلمنا انفسنا", "ربنا", 1),
    (10, "لا تجعلنا فتنه", "ربنا", 2), (14, "مقيم", "", 1), (14, "يقوم الحساب", "", 1),
    (17, "ارحمهما", "وقل", 1), (18, "وهيي لنا", "ربنا", 1), (20, "اشرح لي", "", 4),
    (20, "زدني", "وقل", 1), (21, "لا تذرني", "رب", 1), (23, "همزت", "", 1),
    (23, "وقل رب اغفر", "", 1), (25, "اصرف عنا", "ربنا", 1), (25, "هب لنا", "ربنا", 1),
    (28, "انزلت الي", "فقال", 1), (59, "سبقونا", "ربنا", 1), (66, "اتمم", "ربنا", 1),
    (71, "ولولدي", "", 1),
]
DAILY_HISN = [79, 88, 121, 94, 136, 84, 123, 98, 139, 120, 95, 125, 82, 122, 14]


def daily_quran(sura, words, start, n):
    aya = find(sura, words)
    text = ayat(sura, aya, aya + n - 1)
    if start:
        ws = text.split(" ")
        first = next(i for i, w in enumerate(ws) if bare(w) == start)
        text = " ".join(ws[first:])
    return {"sura": sura, "aya": aya, "q": text}


by_id = {i["id"]: i for g in result for i in g["items"]}
quran = [daily_quran(*d) for d in DAILY_QURAN]
hisn = [{"t": " ".join(p["t"] for p in by_id[i]["parts"] if "t" in p)} for i in DAILY_HISN]
daily = []
while quran or hisn:
    daily += quran[:1] + hisn[:1]
    quran, hisn = quran[1:], hisn[1:]
# not a multiple of 7: Friday shows Al-Kahf, and must not always skip the same one
assert len(daily) % 7
(out.parent / "daily.json").write_text(json.dumps(daily, ensure_ascii=False, indent=1), "utf-8", newline="\n")
print(len(daily), "daily duas")

# --- The whole book, chapter by chapter (assets/adhkar/hisn.json) ---
# Misprints in the chapter names of the source.
TITLES = {"الآذان": "الأذان", "ُلبْس": "لبس", "أو ُ غلب": "أو غلب", "مترلا": "منزلا"}
index, = json.loads((SRC / "index.json").read_text("utf-8-sig")).values()
book = []
for n in sorted(c["ID"] for c in index):
    (title, rows), = json.loads((SRC / f"{n}.json").read_text("utf-8-sig")).items()
    title = " ".join(unicodedata.normalize("NFKC", title).split())
    for wrong, right in TITLES.items():
        title = title.replace(wrong, right)
    book.append({"id": f"hisn_{n}", "en": title, "ar": title, "items": [
        {"id": r["ID"], "repeat": REPEAT.get(r["ID"], r["REPEAT"]), "title": "", "parts": parts(r)}
        for r in rows]})
assert [b["id"] for b in book] == [f"hisn_{n}" for n in range(1, 133)]
assert all(i["parts"] for b in book for i in b["items"])
(out.parent / "hisn.json").write_text(json.dumps(book, ensure_ascii=False, indent=1), "utf-8", newline="\n")
print(len(book), "chapters,", sum(len(b["items"]) for b in book), "items")
