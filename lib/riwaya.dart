import 'package:flutter/widgets.dart';

import 'data/arabic.dart';
import 'data/quran_repository.dart';

/// The two readings in the app. Ad-Duri (from Abu 'Amr) is the one of the
/// plan, memorising, bookmarks and notes; Hafs (from 'Asim) can be read.
/// Neither KFGQPC text says where its lines break: the pages flow.
enum Riwaya {
  doori('Doori', 'Abu ‘Amr · Ad-Duri', 'رواية الدوري عن أبي عمرو'),
  hafs('Hafs', 'Hafs from ‘Asim', 'رواية حفص عن عاصم');

  const Riwaya(this.font, this.name, this.arabic);

  /// Font family of its KFGQPC font.
  final String font;
  final String name, arabic;

  QuranRepository get quran =>
      this == hafs ? QuranRepository.hafs : QuranRepository.instance;

  /// Pages laid out line by line as printed (needs line breaks in the data).
  bool get printedLines => false;

  /// The text as shown. Only the Abu 'Amr data needs its alif of wasl drawn
  /// as in print; the Hafs data already has it.
  String show(String text) => this == doori ? showWasl(text) : text;
}

/// The riwaya of the screens below it; Ad-Duri where none is given.
class RiwayaScope extends InheritedWidget {
  const RiwayaScope({super.key, required this.riwaya, required super.child});
  final Riwaya riwaya;

  static Riwaya of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RiwayaScope>()?.riwaya ??
      Riwaya.doori;

  @override
  bool updateShouldNotify(RiwayaScope old) => old.riwaya != riwaya;
}
