import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app_controller.dart';
import 'l10n.dart';
import 'place.dart';
import 'platform/phone.dart';
import 'screens/main_shell.dart';
import 'screens/welcome_screen.dart';
import 'widgets/quran_ink.dart';

// Palette: the colours of a printed mushaf. Night: cream text on a warm
// dark brown, with a light brown gold. Day: cream paper, deep brown ink.
const brand = Color(0xFF8A5A2B);
const gold = Color(0xFFD4A373); // a fill, with [onGold] on it
const onGold = Color(0xFF2B1A0C);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Gold to write with: light brown at night, deep brown that reads on paper.
Color accent(BuildContext context) => _isDark(context) ? gold : brand;

/// The bar at the top: the colour of the page itself.
Color barColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFF17130F) : const Color(0xFFFAF5EC);

/// What is written on the bars and on [strongColor].
Color onBar(BuildContext context) =>
    _isDark(context) ? const Color(0xFFF2E8D9) : const Color(0xFF2B2118);
Color onBarSoft(BuildContext context) =>
    _isDark(context) ? const Color(0xFFB5A690) : const Color(0xFF7A6A58);

/// The bar at the bottom.
Color navColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFF1D1813) : const Color(0xFFFFFDF8);

/// The fields that stand out: prayer times, the review of memorising.
Color strongColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFF2A2219) : const Color(0xFFF3E8D6);

/// What lies on the page.
Color tileColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFF221C16) : const Color(0xFFFFFDF8);

/// The deep brown card of the last place read, and what is written on it.
Color deepCard(BuildContext context) =>
    _isDark(context) ? const Color(0xFF3A2A1C) : const Color(0xFF6F4521);
const onDeep = Color(0xFFFBF4E8);
const onDeepSoft = Color(0xFFE0CFB8);

/// What differs between Ad-Duri and Hafs: amber at night, a red-brown ink
/// by day.
Color diffColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFFF2A65A) : const Color(0xFFB03A2E);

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
  useOwnBack();
  WidgetsFlutterBinding.ensureInitialized();
  // Web / iPhone home-screen app: SQLite runs as WebAssembly, stored in the
  // browser (IndexedDB), so it keeps working offline.
  if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
  final controller = AppController();
  await controller.load();
  runApp(MaansheQuranApp(controller: controller, welcome: controller.isNew));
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

/// The reader at night: the page nearly black, the letters a soft amber
/// and not a bright cream, so that the screen gives less light. Used in
/// place of the theme while reading, by day and at night.
ThemeData nightReadingTheme() => _night ??= () {
      final t = buildTheme(Brightness.dark);
      const page = Color(0xFF0B0907);
      return t.copyWith(
        scaffoldBackgroundColor: page,
        colorScheme: t.colorScheme.copyWith(
          surface: page,
          onSurface: const Color(0xFFC8B28C),
          onSurfaceVariant: const Color(0xFF8E7F69),
          primary: const Color(0xFFB98C5E),
          outlineVariant: const Color(0xFF2A231B),
        ),
        appBarTheme: t.appBarTheme.copyWith(
          backgroundColor: page,
          foregroundColor: const Color(0xFFC8B28C),
          titleTextStyle: t.appBarTheme.titleTextStyle
              ?.copyWith(color: const Color(0xFFC8B28C)),
        ),
      );
    }();
ThemeData? _night;

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brand,
    brightness: b,
    primary: dark ? gold : brand,
    onPrimary: dark ? onGold : Colors.white,
    primaryContainer: dark ? const Color(0xFF2A2219) : const Color(0xFFF3E8D6),
    onPrimaryContainer:
        dark ? const Color(0xFFF2E8D9) : const Color(0xFF4A2F15),
    surface: dark ? const Color(0xFF17130F) : const Color(0xFFFAF5EC),
    onSurface: dark ? const Color(0xFFF2E8D9) : const Color(0xFF2B2118),
    onSurfaceVariant: dark ? const Color(0xFFB5A690) : const Color(0xFF7A6A58),
    outline: dark ? const Color(0xFF5A4C3C) : const Color(0xFFCDBFAA),
    outlineVariant: dark ? const Color(0xFF32291F) : const Color(0xFFEADFCC),
    secondaryContainer:
        dark ? const Color(0xFF2E251C) : const Color(0xFFF3E8D6),
    onSecondaryContainer:
        dark ? const Color(0xFFF2E8D9) : const Color(0xFF4A2F15),
    surfaceContainerLow:
        dark ? const Color(0xFF1C1712) : const Color(0xFFFAF5EC),
    surfaceContainer: dark ? const Color(0xFF1C1712) : const Color(0xFFFAF5EC),
    surfaceContainerHigh:
        dark ? const Color(0xFF221C16) : const Color(0xFFFFFDF8),
    surfaceContainerHighest:
        dark ? const Color(0xFF32291F) : const Color(0xFFEDE3D2),
  );
  // Plain shapes with thin lines: nothing floats, nothing is a pill.
  final line = scheme.outlineVariant;
  final corner =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  OutlineInputBorder box(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c));
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    textTheme: _textTheme,
    fontFamily: _uiFont,
    fontFamilyFallback: _fallback,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: barColor(b),
      foregroundColor: dark ? const Color(0xFFF2E8D9) : const Color(0xFF2B2118),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      // A style given here replaces the theme's font, so each one names the
      // fallbacks again: otherwise an Arabic word fetches a font from the
      // internet, and without it shows empty boxes.
      titleTextStyle: TextStyle(
          fontFamily: _uiFont,
          fontFamilyFallback: _fallback,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: dark ? const Color(0xFFF2E8D9) : const Color(0xFF2B2118)),
      systemOverlayStyle: barStyle(b),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: TextStyle(
          fontFamily: _uiFont,
          fontFamilyFallback: _fallback,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface),
      subtitleTextStyle: TextStyle(
          fontFamily: _uiFont,
          fontFamilyFallback: _fallback,
          fontSize: 12.5,
          color: scheme.onSurfaceVariant),
    ),
    // back: a chevron in a soft rounded square, on every page
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2A2219) : const Color(0xFFF0E4D2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.chevron_left_rounded, size: 26),
      ),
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
      fillColor: dark ? const Color(0xFF221C16) : const Color(0xFFFFFDF8),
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
  const MaansheQuranApp(
      {super.key, required this.controller, this.welcome = false});
  final AppController controller;

  /// Begins with the questions of the first opening.
  final bool welcome;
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
        home: _Start(controller: controller, welcome: welcome),
      ),
    );
  }
}

class _Start extends StatefulWidget {
  const _Start({required this.controller, required this.welcome});
  final AppController controller;
  final bool welcome;

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> with WidgetsBindingObserver {
  late bool _welcome = widget.welcome;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => widget.controller.phoneLookChanged();

  @override
  Widget build(BuildContext context) => _welcome
      ? WelcomeScreen(
          controller: widget.controller,
          onDone: () => setState(() => _welcome = false))
      : MainShell(controller: widget.controller);
}
