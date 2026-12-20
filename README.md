# Maanshe Quran (Flutter + SQLite)

Offline Quran reader, **riwayat Ad-Duri 'an Abi 'Amr (رواية الدوري عن أبي عمرو)**, with
**Hafs 'an 'Asim** as a second riwaya, rendered as real Arabic text (no PDF or page images).
Until December 2026 the main riwaya was As-Susi 'an Abi 'Amr; at the owner's request Ad-Duri
replaced it (same numbering and pages, so bookmarks, plan and notes carry over).
Successor of the PWA https://maanshe-quran.netlify.app/ (repo `Caynanshe63/maanshe-quran`).

## Features
- **Two reading modes**, chosen in the settings:
  - **Mushaf**: 604 pages, each with exactly the ayat of the printed page, surah title
    frames and basmala. The KFGQPC Ad-Duri and Hafs data do not mark where each line breaks,
    so the words of a page flow and are fitted to the screen (not the printed 15 lines). Right-to-left page swipe, next/previous
    buttons, go to page, surah + juz + page shown.
  - **Ayah by Ayah**: one surah at a time, every ayah in its own section with its
    number, page and juz. Lazy list (fast even for Al-Baqarah), surah picker, previous/next
    surah, go to ayah, adjustable text size.
- **Search** in the Quran text (offline). Diacritics, alif and hamza spellings are ignored,
  so everyday spelling (e.g. `يؤمنون`, `الصراط`, `مالك يوم الدين`) finds the Uthmani text.
  Results show surah, ayah number and page; tap to open in the current mode.
- 114 surahs with Arabic/English names, numbers, ayah counts and search.
- Reading position (surah, ayah, page) is shared by both modes and restored on start.
- Bookmarks (Mushaf: bookmark icon, Ayah mode: long-press).
- Light / dark theme, saved.
- Mushaf pages can be enlarged with two fingers; both modes have a full screen.
- Daily plan with a streak, adhkar whose counts are kept for the day, and a tasbih counter.
- 100% offline: the Quran text, font and search index ship inside the app.

## Quran text: source and verification

### Ad-Duri (main riwaya)
| | |
|---|---|
| Text | **KFGQPC Doori Uthmanic Data v0.9 (update 1.0)**, King Fahd Complex, mirror `thetruetruth/quran-data-kfgqpc` (`doori/`) |
| Font | **KFGQPC Doori Uthmanic v0.9** (`assets/fonts/doori.9.ttf`, sha256 `8a3c14c5…5c7bf746`) |
| Source file | `data_source/kfgqpc_doori/DooriData_v09.json`, sha256 `169b949d…1dc90d7d` (identical from GitHub raw and jsDelivr at commit `e35e7b59`) |

`python tool/build_quran_db.py doori` writes `assets/quran/doori.db` with the same checks as below
(6217 ayat, order, **all 114 surah start pages equal the Abu 'Amr PDF**). Its page and line
fields equal the As-Susi data for every ayah. The only line breaks in its text are the 5 ayat
that go on to the next page; those are split there, one part on each page. Ad-Duri readings
are checked in tests (e.g. `يُؤۡمِنُونَ` with hamza, `فِيهِۛ هُدٗى` without idgham kabir).
The adhkar, daily duas and Hisn al-Muslim quote the Ad-Duri text (`tool/build_adhkar.py`).

### As-Susi (former main riwaya, kept as a source)
| | |
|---|---|
| Text | **KFGQPC Soosi Uthmanic Data v0.9 (update 1.0)**, King Fahd Glorious Quran Printing Complex ([qurancomplex.gov.sa/techquran/dev](https://qurancomplex.gov.sa/en/techquran/dev/)), via the mirror `thetruetruth/quran-data-kfgqpc` |
| Font | **KFGQPC SOOSI Uthmanic Script v0.09** (`assets/fonts/soosi.9.ttf`) |
| Source file | `data_source/kfgqpc_soosi/SoosiData09.json`, sha256 `81af6383…5a82aa81b` (identical from GitHub raw and jsDelivr) |

`tool/build_quran_db.py soosi` builds `assets/quran/quran.db` (no longer shipped) from that file **without editing
the text**, and fails if any check fails:
- sha256 of the source; 114 surahs; 6217 ayat; surah and ayah order without gaps; no empty ayah
- every ayah splits into exactly the number of mushaf lines its `line_start/line_end` says
- every page has lines 1–15 (1–8 on pages 1–2) with no gaps; titles/basmala fill exactly the free lines
- **all 114 surah start pages equal the As-Susi PDF** (`data_source/as-susi.pdf`)
- the basmala header text is taken from An-Naml 27:30 in the same data (not typed by hand)

The As-Susi readings are present (checked in tests), e.g. `مَّلِكِ` (1:3, no alif), `يُومِنُونَ`
(hamza dropped), idgham kabir `فِيهۛ هُّدٗى`, `يُعَذِّب مَّن`.

### Known difference: ayah numbering
The page content of the KFGQPC data matches the PDF, but the **ayah numbering differs**:
KFGQPC numbers both Abu 'Amr narrations (As-Susi and Ad-Duri) with **6217 ayat**
(Al-Baqarah = 285), while the PDF (`res_hezzat`, Word/Acrobat) uses the **Basri count**
(Al-Baqarah = 287). The words are the same; only where some ayat are split/numbered differs.
No verified digital text with the Basri numbering was found, so the app uses the official KFGQPC
numbering rather than re-numbering it by hand.

### Second riwaya: Hafs from 'Asim
The Quran tab offers four cards: **Abu 'Amr · Ad-Duri** (the main riwaya: plan, bookmarks, notes, search),
**Hafs from 'Asim**, learning to read Arabic, and where the two riwayat differ.

| | |
|---|---|
| Text | **KFGQPC Hafs Uthmanic Data v0.18 (update 10.0)**, King Fahd Complex, same mirror (`hafs/`) |
| Font | **KFGQPC Uthmanic Hafs v18** (`assets/fonts/hafs.18.ttf`, sha256 `a0636e68…7f9cbec3a`) |
| Source file | `data_source/kfgqpc_hafs/hafsData_v18.json`, sha256 `5d8bb917…f20ba140` (identical from GitHub raw and jsDelivr) |

`python tool/build_quran_db.py hafs` builds `assets/quran/hafs.db` with the same checks (sha256,
114 surahs, **6236 ayat**, order, no empty ayah, basmala from 27:30), text unedited.
**The Hafs data has no line breaks** (only the first and last line of each ayah), so Hafs pages
show exactly the ayat of each printed page as flowing text fitted to the page, not the printed
lines. (Computing the breaks reproduced only ~52% of the known As-Susi lines, so it was not used.)

`tool/build_differences.py` (run after every Hafs build) aligns both texts word by word per surah
(difflib; signs that only mark pauses or wasl are ignored for the comparison) and stores
**1522 places in 96 surahs** (Ad-Duri vs Hafs) in `hafs.db` table `differences(sura, doori_aya, doori, hafs_aya,
hafs, doori_words, hafs_words)` (which words of which ayah), shown in *Where they differ*
ayah by ayah, the whole ayah of each riwaya with what differs in colour; the reader of each riwaya
colours the same words (switch in Settings). The words shown are copied from the two KFGQPC texts.
Hafs keeps its own last place (`hafs_sura/aya/page` settings); plan, bookmarks, notes and search
stay with Ad-Duri. (The Hafs copy on the phone is `quran_kfgqpc_hafs_v5.db`: v1 compared with As-Susi, v2 to v4
still listed places where only Ad-Duri's signs of imala, taqlil or tasheel differ, and the basmala of Al-Fatihah. At the owner's request those are left out: the signs
below a letter (U+06EA, U+06ED) in place of Hafs' fatha or kasra, or tasheel (U+06EC) on the letter of Hafs' hamza, with ي for ى or ا for إ, is not counted as a difference. Where Abu 'Amr leaves out a hamza
because two meet (هَٰٓؤُلَآ إِن), the next word is shown too.)

## Somali translation and hadith
- **Translation of the meanings** (Somali, Abdullah Hasan Yaqoub, QuranEnc.com, V1.0.27):
  `data_source/quranenc_somali_yacob/`, built unchanged into `assets/quran/somali_yacob.db` by
  `tool/build_translation.py`, with which Ad-Duri ayah each Hafs ayah is in. Shown under each ayah
  (Ayah by Ayah, switch in Settings or the menu) and for the page in the Mushaf (translate button).
- **Hadith** (Somali, translated and explained, HadeethEnc.com, downloaded 2026-12-20):
  `data_source/hadeethenc_so/`, copied unchanged to `assets/hadith/hadeethenc_so.db` by
  `tool/build_hadith.py`. Quran tab > Hadith, and a hadith of the day on Home.
- Both are offline and unchanged. At the owner's request the sources are named only in Settings >
  About (the translation with its version), not on the reading pages, and the hadith without the
  download date (the site gives no version number; the date is kept in its data_source README).
  See the terms in the README in each data_source folder. When a source publishes a new version, update it there.

## Data layout (SQLite)
`assets/quran/doori.db` and `hafs.db` (read-only, copied to the device on first start):

| table | columns |
|---|---|
| `surahs` | number, name_ar, name_en, name_uthmani, page, ayah_count |
| `ayahs` | id, sura, aya, juz, page, page_end, line_start, line_end, text, search |
| `mushaf_lines` | page, line, kind (ayah/title/basmala), sura, aya, text |
| `meta` | source, narration, numbering, sha256, basmala |

`maanshe_user.db` (user data): `bookmarks(sura, aya, page)`, `settings(key, value)`:
`dark_mode`, `reading_mode`, `last_sura`, `last_aya`, `last_page`, `ayah_font_size`.

## Code map
```
lib/main.dart                 app + theme (brand brown/tan/cream), font family 'Soosi'
lib/app_controller.dart       state: theme, mode, shared reading position, font size
lib/data/quran_repository.dart  Quran DB (pages, surahs, ayat, search)
lib/data/arabic.dart          search normalisation (same rules as the Python build)
lib/db/app_database.dart      bookmarks + settings
lib/widgets/mushaf_page.dart  renders one 15-line page from text
lib/screens/                  home, mushaf, ayah, search, bookmarks, surah picker
tool/build_quran_db.py        builds + validates doori.db / hafs.db (and the old quran.db)
test/                         data, search, flow and rendering tests
```

## Build / run
Requirements: Flutter 3.22+ (built with 3.50.3), Android SDK, JDK 17+.
```
flutter pub get
flutter test                      # 41 tests: data, search, flow, rendering (writes build/render/*.png)
flutter run                       # phone/emulator
flutter build apk --release       # build/app/outputs/flutter-apk/app-release.apk
```
To rebuild a Quran DB: `python tool/build_quran_db.py doori` (or `hafs`), then change `_fileName` in
`lib/data/quran_repository.dart` so installed apps pick up the new copy.

### iOS
Needs a Mac with Xcode (iOS apps cannot be built on Windows).
1. Copy the project to the Mac, install Flutter and Xcode, run `sudo gem install cocoapods` (or `brew install cocoapods`).
2. `flutter pub get && cd ios && pod install && cd ..`
3. Open `ios/Runner.xcworkspace` in Xcode → Runner → Signing & Capabilities → choose your Apple ID team and a unique bundle id (e.g. `com.maanshe.maansheQuran`).
4. Connect the iPhone and run `flutter run --release`, or `flutter build ipa` for TestFlight / App Store.

## Licences
The KFGQPC font and data are © King Fahd Glorious Quran Printing Complex and come with
their own end-user licence (embedded in the font file). Read it before publishing the app
in a store.

## iPhone / web (offline)
Every push to `main` publishes https://caynanshe63.github.io/maanshe-quran-app/ (`.github/workflows/pages.yml`).
On iPhone: open it in Safari → Share → **Add to Home Screen**, open the new icon once with internet on
until the app appears. Everything is then stored; it needs no internet after that.
`web/offline.js` stores the files (resumable, sha256-checked); `web/sw.js` serves them.
On the first visit the splash shows the download progress and the app opens once everything is
stored. Files come from the jsDelivr CDN first (branch `web-build`, written by the Pages workflow
and pinned by commit) or from GitHub Pages; `offline.js` measures them and uses the fastest.

Icons: edit `tool/app_icon.svg`, then run `python tool/gen_icons.py` (web, Android, iOS).

## Daily wird, streak, adhkar
- `lib/wird.dart`: the goal (ayat, pages, hizb or juz per day), where each part starts and ends, and
  the streak. Days are stored in `wird_days` of `maanshe_user.db`. Hizb starts: `lib/data/hizb.dart`.
- `assets/adhkar/adhkar.json` is built by `tool/build_adhkar.py` from `data_source/hisn_almuslim/`
  (Hisn al-Muslim, hisnmuslim.com API). Its Hafs quotations are replaced by the Ad-Duri text of
  `doori.db`. Three vowel misprints of the source are corrected (`MISPRINTS`).

- `lib/adhkar_progress.dart`: today's adhkar counts, one JSON value in `settings` (`adhkar_today`).
  The tasbih counter uses `tasbih_count` and `tasbih_target`.

- `assets/adhkar/hisn.json`: the whole of Hisn al-Muslim (132 chapters, 267 texts), same script and rules.
  Adhkar are shown one at a time (`DhikrReader`), with a celebration after the last.
- `lib/dhikr_bookmarks.dart`: bookmarked adhkar, one JSON value in `settings` (`dhikr_bookmarks`).
- `lib/widgets/quran_ink.dart`: the Quran font has one weight, so thicker letters are drawn by repeating
  the letter slightly shifted (setting `ink`). Adhkar are drawn with the sukun and lam-alif of the Quran text.

## Languages
Somali (default) and English, interface only: `lib/l10n.dart`; download messages in `web/offline.js`.
The Quran and the adhkar text are never translated.

The alif of wasl is shown as ٱ, like in the Abu 'Amr PDF (`showWasl` in `lib/data/arabic.dart`); `doori.db`
keeps the original KFGQPC spelling. The line over the words of prostration is
not shown either (the PDF has only ۩). The dot of an eased hamza stays: it is part of the reading and is in the PDF.
