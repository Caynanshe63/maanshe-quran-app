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

// Brand palette: coffee brown, tan, peach and cream.
const brandBrown = Color(0xFF7A5243);
const brandTan = Color(0xFFCC9B76);
const brandPeach = Color(0xFFFCE9D4);
const brandCream = Color(0xFFFFFAF4);
const brandNight = Color(0xFF1D1512);
const brandFlame = Color(0xFFF2A24B);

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
    seedColor: brandBrown,
    brightness: b,
    primary: dark ? const Color(0xFFE3B88F) : brandBrown,
    onPrimary: dark ? const Color(0xFF3A241B) : Colors.white,
    primaryContainer: dark ? const Color(0xFF3B2A22) : brandPeach,
    onPrimaryContainer:
        dark ? const Color(0xFFF6E3CF) : const Color(0xFF4A3026),
    surface: dark ? brandNight : brandCream,
    onSurface: dark ? const Color(0xFFF0E4D8) : const Color(0xFF33251E),
    onSurfaceVariant: dark ? const Color(0xFFC9B2A0) : const Color(0xFF7A6150),
    outlineVariant: dark ? const Color(0xFF45332A) : const Color(0xFFEBDCCB),
    secondaryContainer: dark ? const Color(0xFF45332A) : brandPeach,
    onSecondaryContainer:
        dark ? const Color(0xFFF6E3CF) : const Color(0xFF4A3026),
    surfaceContainerLow: dark ? const Color(0xFF261C17) : brandCream,
    surfaceContainer: dark ? const Color(0xFF261C17) : brandCream,
    surfaceContainerHigh: dark ? const Color(0xFF2C201A) : brandCream,
    surfaceContainerHighest:
        dark ? const Color(0xFF32251F) : const Color(0xFFF8ECDD),
  );
  // Plain shapes with thin lines: nothing floats, nothing is a pill.
  final line = scheme.outlineVariant;
  final corner =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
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
      backgroundColor: scheme.surface,
      foregroundColor: dark ? scheme.primary : const Color(0xFF4A3026),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      systemOverlayStyle:
          dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            letterSpacing: 0,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          )),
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
