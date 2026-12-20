# Somali translation of the meanings of the Quran (QuranEnc.com)

- Translation: Abdullah Hasan Yaqoub (Sheekh Cabdullaahi Xasan Yacquub),
  key `somali_yacob`, version **V1.0.27** (last update 03/11/2026 on the site).
- Source: https://quranenc.com/en/browse/somali_yacob
- File: `somali_yacob.sqlite`, downloaded 2026-12-20 from
  https://quranenc.com/en/home/d/sqlite/somali_yacob
- sha256 `f76874f09973ccbcda34d51b4b01e8c195378423acf102751940c3f9fb3a3295`
- Table `translations(id, sura, aya, translation, footnotes)`: 6236 rows, the
  ayat as Hafs counts them.

Terms of QuranEnc (verbatim): "Contents of the translations can be downloaded
and re-published, with the following terms and conditions: 1. No modification,
addition, or deletion of the content. 2. Clearly referring to the publisher and
the source (QuranEnc.com). 3. Mentioning the version number when re-publishing
the translation. 4. Notifying the source (QuranEnc.com) of any note on the
translation. 5. Updating the translation according to the latest version issued
from the source (QuranEnc.com). 6. Inappropriate advertisements must not be
included when displaying translations of the meanings of the Noble Quran."

`tool/build_translation.py` copies the text unchanged into
`assets/quran/somali_yacob.db` and adds which Ad-Duri ayah each Hafs ayah is in.
When QuranEnc publishes a new version: download it here, update the version and
sha256 in this file and in the tool, run the tool.
