import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app_controller.dart';
import 'l10n.dart';
import 'place.dart';
import 'screens/main_shell.dart';
import 'widgets/quran_ink.dart';

// Palette. Night: warm cream text on near-black, with brass. Day: white
// cards on a light page, deep green and gold.
const brandGreen = Color(0xFF1E5A45);
const gold = Color(0xFFD4A93E); // a fill, with [onGold] on it
const onGold = Color(0xFF1A1408);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Gold to write with: brass at night, a darker brass that reads on paper.
Color accent(BuildContext context) =>
    _isDark(context) ? gold : const Color(0xFF8E6A12);

/// The bar at the top: the colour of the page itself.
Color barColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFF121413) : const Color(0xFFFAFAF7);

/// What is written on the bars and on [strongColor].
Color onBar(BuildContext context) =>
    _isDark(context) ? const Color(0xFFEEE9DF) : const Color(0xFF1C1F1D);
Color onBarSoft(BuildContext context) =>
    _isDark(context) ? const Color(0xFFA8A194) : const Color(0xFF6B706C);

/// The bar at the bottom.
Color navColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFF181B19) : const Color(0xFFFFFFFF);

/// The fields that stand out: prayer times, the review of memorising.
Color strongColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFF1F2924) : const Color(0xFFEAF1EC);

/// What lies on the page.
Color tileColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFF1B1E1C) : const Color(0xFFFFFFFF);

/// The green card of the last place read, and what is written on it.
Color deepCard(BuildContext context) =>
    _isDark(context) ? const Color(0xFF1D4636) : brandGreen;
const onDeep = Color(0xFFF3F1EA);
const onDeepSoft = Color(0xFFC5D3CB);

/// The page where long text is read: lighter than the other pages.
Color? readingPage(BuildContext context) =>
    _isDark(context) ? null : const Color(0xFFFFFDF8);

/// The clock and battery above the app: light at night, dark by day. On the
/// web the colour is given to the phone for the strip above the app.
SystemUiOverlayStyle barStyle(Brightness b) => (b == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark)
    .copyWith(statusBarColor: barColor(b));

/// Font family of the KFGQPC Ad-Duri Uthmanic font (assets/fonts/doori.9.ttf).
const quranFont = 'Doori';

/// Arabic outside the Quran text: surah names, menus, search box.
const arabicUiFont = 'ArabicUi';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web / iPhone home-screen app: SQLite runs as WebAssembly, stored in the
  // browser (IndexedDB), so it keeps working offline.
  if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
  final controller = AppController();
  await controller.load();
  runApp(MaansheQuranApp(controller: controller));
}

/// Material's default styles put space between letters. That breaks joined
/// Arabic letters (lam-alif is then drawn as two letters), so it is set to 0.
const _joined = TextStyle(letterSpacing: 0);
const _textTheme = TextTheme(
  displayLarge: _joined,
  displayMedium: _joined,
  displaySmall: _joined,
  headlineLarge: _joined,
  headlineMedium: _joined,
  headlineSmall: _joined,
  titleLarge: _joined,
  titleMedium: _joined,
  titleSmall: _joined,
  bodyLarge: _joined,
  bodyMedium: _joined,
  bodySmall: _joined,
  labelLarge: _joined,
  labelMedium: _joined,
  labelSmall: _joined,
);

// On the web nothing may be fetched from the internet: use bundled fonts
// (Latin: Roboto; Arabic: Amiri).
const _uiFont = kIsWeb ? 'AppSans' : null;
const _fallback = [arabicUiFont, quranFont];

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    brightness: b,
    primary: dark ? gold : brandGreen,
    onPrimary: dark ? onGold : Colors.white,
    primaryContainer: dark ? const Color(0xFF242B27) : const Color(0xFFE3EEE7),
    onPrimaryContainer:
        dark ? const Color(0xFFEEE9DF) : const Color(0xFF14402F),
    surface: dark ? const Color(0xFF121413) : const Color(0xFFF4F5F2),
    onSurface: dark ? const Color(0xFFEEE9DF) : const Color(0xFF1C1F1D),
    onSurfaceVariant: dark ? const Color(0xFFA8A194) : const Color(0xFF6B706C),
    outline: dark ? const Color(0xFF55524B) : const Color(0xFFB9BEB9),
    outlineVariant: dark ? const Color(0xFF2C302D) : const Color(0xFFE3E6E1),
    secondaryContainer:
        dark ? const Color(0xFF28312C) : const Color(0xFFE3EEE7),
    onSecondaryContainer:
        dark ? const Color(0xFFEEE9DF) : const Color(0xFF14402F),
    surfaceContainerLow:
        dark ? const Color(0xFF161917) : const Color(0xFFF4F5F2),
    surfaceContainer: dark ? const Color(0xFF161917) : const Color(0xFFF4F5F2),
    surfaceContainerHigh:
        dark ? const Color(0xFF1B1E1C) : const Color(0xFFFFFFFF),
    surfaceContainerHighest:
        dark ? const Color(0xFF2C302D) : const Color(0xFFE6E9E4),
  );
  // Plain shapes with thin lines: nothing floats, nothing is a pill.
  final line = scheme.outlineVariant;
  final corner = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  OutlineInputBorder box(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c));
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    textTheme: _textTheme,
    fontFamily: _uiFont,
    fontFamilyFallback: _fallback,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: barColor(b),
      foregroundColor: dark ? const Color(0xFFEEE9DF) : const Color(0xFF1C1F1D),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      systemOverlayStyle: barStyle(b),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? scheme.primary
                : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface),
        side: WidgetStatePropertyAll(BorderSide(color: line)),
        shape: WidgetStatePropertyAll(corner),
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(44)),
        padding:
            const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            shape: corner, minimumSize: const Size(64, 46))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            shape: corner,
            side: BorderSide(color: scheme.primary.withValues(alpha: .5)),
            minimumSize: const Size(64, 46))),
    textButtonTheme:
        TextButtonThemeData(style: TextButton.styleFrom(shape: corner)),
    chipTheme: ChipThemeData(shape: corner, side: BorderSide(color: line)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B1E1C) : const Color(0xFFFFFFFF),
      enabledBorder: box(line),
      focusedBorder: box(scheme.primary),
      border: box(line),
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
    ),
    dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    bottomSheetTheme: const BottomSheetThemeData(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    ),
  );
}

class MaansheQuranApp extends StatelessWidget {
  const MaansheQuranApp({super.key, required this.controller});
  final AppController controller;
  static final _observers = <NavigatorObserver>[Place.instance];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.dark,
      builder: (context, dark, _) => MaterialApp(
        title: 'Maanshe Quran',
        debugShowCheckedModeBanner: false,
        navigatorObservers: _observers,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        // Above the navigator, so every screen and dialog follows it.
        builder: (context, child) => ValueListenableBuilder<AppLang>(
          valueListenable: controller.lang,
          builder: (context, lang, _) => L10n(
            lang: lang,
            child: ValueListenableBuilder<InkWeight>(
              valueListenable: controller.ink,
              builder: (_, ink, __) => QuranInk(weight: ink, child: child!),
            ),
          ),
        ),
        home: MainShell(controller: controller),
      ),
    );
  }
}
