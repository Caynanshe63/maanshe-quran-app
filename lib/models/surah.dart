import '../riwaya.dart';

class Surah {
  final int number;
  final String nameAr;
  final String nameEn;

  /// Name as written in the KFGQPC data, for the Uthmani font.
  final String nameUthmani;
  final int page;
  final int ayahCount;

  const Surah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.nameUthmani,
    required this.page,
    required this.ayahCount,
  });

  factory Surah.fromMap(Map<String, Object?> m) => Surah(
        number: m['number'] as int,
        nameAr: m['name_ar'] as String,
        nameEn: m['name_en'] as String,
        nameUthmani: m['name_uthmani'] as String,
        page: m['page'] as int,
        ayahCount: m['ayah_count'] as int,
      );

  /// Every surah except Al-Fatihah (its basmala is printed as its own line
  /// but not numbered in this count) and At-Tawbah shows a basmala header.
  bool get hasBasmalaHeader => number != 9;
}

class Ayah {
  final int sura;
  final int aya;
  final int juz;
  final int page;

  /// Uthmani text exactly as in the KFGQPC source, ending with the ayah
  /// number (rendered as an ayah-end mark by the font).
  final String text;

  const Ayah({
    required this.sura,
    required this.aya,
    required this.juz,
    required this.page,
    required this.text,
  });

  factory Ayah.fromMap(Map<String, Object?> m) => Ayah(
        sura: m['sura'] as int,
        aya: m['aya'] as int,
        juz: m['juz'] as int,
        page: m['page'] as int,
        text: m['text'] as String,
      );
}

enum LineKind { ayah, title, basmala }

/// One of the 15 lines of a mushaf page.
class MushafLine {
  final int page;
  final int line;
  final LineKind kind;
  final int sura;

  /// First ayah that appears on this line (0 for header lines).
  final int aya;
  final String text;

  const MushafLine({
    required this.page,
    required this.line,
    required this.kind,
    required this.sura,
    required this.aya,
    required this.text,
  });

  factory MushafLine.fromMap(Map<String, Object?> m) => MushafLine(
        page: m['page'] as int,
        line: m['line'] as int,
        kind: LineKind.values.byName(m['kind'] as String),
        sura: m['sura'] as int,
        aya: m['aya'] as int,
        text: m['text'] as String,
      );
}

class SearchHit {
  final Ayah ayah;
  final String surahName;
  const SearchHit(this.ayah, this.surahName);
}

class Bookmark {
  final int id;
  final int sura;
  final int aya;
  final int page;
  final DateTime createdAt;

  /// Whose ayah it is: the two riwayat number them differently.
  final Riwaya riwaya;

  const Bookmark({
    required this.id,
    required this.sura,
    required this.aya,
    required this.page,
    required this.createdAt,
    this.riwaya = Riwaya.doori,
  });

  factory Bookmark.fromMap(Map<String, Object?> m,
          [Riwaya riwaya = Riwaya.doori]) =>
      Bookmark(
        riwaya: riwaya,
        id: m['id'] as int,
        sura: m['sura'] as int,
        aya: m['aya'] as int,
        page: m['page'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );
}
