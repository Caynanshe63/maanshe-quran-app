import 'package:flutter/widgets.dart';

import 'data/arabic.dart';
import 'data/quran_repository.dart';

/// The two readings in the app. As-Susi (from Abu 'Amr) is the one of the
/// plan, memorising, bookmarks and notes; Hafs (from 'Asim) can be read.
enum Riwaya {
  soosi('Soosi', 'Abu ‘Amr · As-Susi', 'رواية السوسي عن أبي عمرو'),
  hafs('Hafs', 'Hafs from ‘Asim', 'رواية حفص عن عاصم');

  const Riwaya(this.font, this.name, this.arabic);

  /// Font family of its KFGQPC font.
  final String font;
  final String name, arabic;

  QuranRepository get quran =>
      this == hafs ? QuranRepository.hafs : QuranRepository.instance;

  /// The Hafs data has no line breaks inside a page: its pages flow.
  bool get printedLines => this == soosi;

  /// The text as shown. Only the As-Susi data needs its alif of wasl drawn
  /// as in print; the Hafs data already has it.
  String show(String text) => this == soosi ? showWasl(text) : text;
}

/// The riwaya of the screens below it; As-Susi where none is given.
class RiwayaScope extends InheritedWidget {
  const RiwayaScope({super.key, required this.riwaya, required super.child});
  final Riwaya riwaya;

  static Riwaya of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RiwayaScope>()?.riwaya ??
      Riwaya.soosi;

  @override
  bool updateShouldNotify(RiwayaScope old) => old.riwaya != riwaya;
}
