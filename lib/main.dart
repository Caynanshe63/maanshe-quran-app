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

// Palette: the deep green and the gold of a printed mushaf, on a light page.
const brandGreen = Color(0xFF14695C);
const gold = Color(0xFFE2AE45);
const onGold = Color(0xFF2E2206);

/// The bars at the top and the bottom, and what is written on them.
Color barColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFF12332E) : const Color(0xFF0E4D45);
const onBar = Color(0xFFF3FAF7);
const onBarSoft = Color(0xFFB5D2CA);

/// What lies on the page: white, without a border.
Color tileColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF182A26)
        : Colors.white;

/// The page where long text is read: lighter than the other pages.
Color? readingPage(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? null
        : const Color(0xFFFCFEFC);

/// Light clock and battery on the top bar. On the web the colour is given to
/// the phone for the strip above the app.
SystemUiOverlayStyle barStyle(Brightness b) =>
    SystemUiOverlayStyle.light.copyWith(statusBarColor: barColor(b));

/// Font family of the KFGQPC As-Susi Uthmanic font (assets/fonts/soosi.9.ttf).
const quranFont = 'Soosi';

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
    primary: dark ? const Color(0xFF84D1BF) : brandGreen,
    onPrimary: dark ? const Color(0xFF06302A) : Colors.white,
    primaryContainer: dark ? const Color(0xFF1F3D37) : const Color(0xFFDCEDE7),
    onPrimaryContainer:
        dark ? const Color(0xFFD5EDE6) : const Color(0xFF0E4D45),
    surface: dark ? const Color(0xFF0D1917) : const Color(0xFFEEF4F1),
    onSurface: dark ? const Color(0xFFE4EEEA) : const Color(0xFF16241F),
    onSurfaceVariant: dark ? const Color(0xFFA3BBB4) : const Color(0xFF546A63),
    outlineVariant: dark ? const Color(0xFF2B423C) : const Color(0xFFD3E0DB),
    secondaryContainer:
        dark ? const Color(0xFF24453E) : const Color(0xFFDCEDE7),
    onSecondaryContainer:
        dark ? const Color(0xFFD5EDE6) : const Color(0xFF0E4D45),
    surfaceContainerLow:
        dark ? const Color(0xFF12211E) : const Color(0xFFEEF4F1),
    surfaceContainer: dark ? const Color(0xFF12211E) : const Color(0xFFEEF4F1),
    surfaceContainerHigh: dark ? const Color(0xFF182A26) : Colors.white,
    surfaceContainerHighest:
        dark ? const Color(0xFF2B423C) : const Color(0xFFDFEAE6),
  );
  // Plain shapes with thin lines: nothing floats, nothing is a pill.
  final line = scheme.outlineVariant;
  final corner = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  OutlineInputBorder box(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: c));
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    textTheme: _textTheme,
    fontFamily: _uiFont,
    fontFamilyFallback: _fallback,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: barColor(b),
      foregroundColor: onBar,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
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
      fillColor: dark ? const Color(0xFF182A26) : Colors.white,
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
