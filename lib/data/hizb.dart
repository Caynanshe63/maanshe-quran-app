/// First ayah (surah, ayah) of each of the 60 hizbs, in the numbering of the
/// KFGQPC Abu 'Amr mushaf (As-Susi and Ad-Duri share its pages). The first hizb of a juz starts with the juz; the
/// second starts at the 9th of the 16 division marks of the juz (the mark is
/// omitted in the text where a surah begins). Compared with Tanzil's list of
/// the Hafs editions every start is the same or within a few ayat; where they
/// differ, the mark of this mushaf is used (for example hizb 22 at 10:31).
/// Juz 11 and 26 begin at the sign of the mushaf, 9:95 and 46:1, not where
/// the data's juz numbers change (see tool/build_quran_db.py).
/// The hizb (1 to 60) the ayah [sura]:[aya] of Ad-Duri is in.
int hizbOf(int sura, int aya) {
  var n = 1;
  for (final (i, (s, a)) in hizbStarts.indexed) {
    if (s < sura || (s == sura && a <= aya)) n = i + 1;
  }
  return n;
}

const hizbStarts = <(int, int)>[
  (1, 1), (2, 74), // juz 1
  (2, 141), (2, 201), // juz 2
  (2, 251), (3, 15), // juz 3
  (3, 91), (3, 171), // juz 4
  (4, 24), (4, 87), // juz 5
  (4, 147), (5, 29), // juz 6
  (5, 84), (6, 37), // juz 7 (as in Hafs, a little before the sign)
  (6, 112), (7, 1), // juz 8
  (7, 87), (7, 171), // juz 9
  (8, 41), (9, 34), // juz 10
  (9, 95), (10, 31), // juz 11
  (11, 6), (11, 83), // juz 12
  (12, 53), (13, 21), // juz 13
  (15, 1), (16, 51), // juz 14
  (17, 1), (17, 101), // juz 15
  (18, 74), (20, 1), // juz 16
  (21, 1), (22, 1), // juz 17
  (23, 1), (24, 21), // juz 18
  (25, 21), (26, 111), // juz 19
  (27, 58), (28, 51), // juz 20
  (29, 46), (31, 21), // juz 21
  (33, 31), (34, 24), // juz 22
  (36, 27), (37, 146), // juz 23
  (39, 31), (40, 41), // juz 24
  (41, 46), (43, 23), // juz 25
  (46, 1), (48, 18), // juz 26
  (51, 31), (55, 1), // juz 27
  (58, 1), (62, 1), // juz 28
  (67, 1), (72, 1), // juz 29
  (78, 1), (87, 1), // juz 30
];
