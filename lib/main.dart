import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_controller.dart';
import 'screens/home_screen.dart';

const brandGreen = Color(0xFF0F3D2E);
const brandGold = Color(0xFFC9A24B);

/// Font family of the KFGQPC As-Susi Uthmanic font (assets/fonts/soosi.9.ttf).
const quranFont = 'Soosi';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.load();
  runApp(MaansheQuranApp(controller: controller));
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    brightness: b,
    primary: dark ? brandGold : brandGreen,
    surface: dark ? const Color(0xFF0E1714) : const Color(0xFFFBF8F1),
    onSurface: dark ? const Color(0xFFE8E2D4) : const Color(0xFF1B1B1B),
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF0E1714) : brandGreen,
      foregroundColor: dark ? brandGold : Colors.white,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
  );
}

class MaansheQuranApp extends StatelessWidget {
  const MaansheQuranApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.dark,
      builder: (context, dark, _) => MaterialApp(
        title: 'Maanshe Quran',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: HomeScreen(controller: controller),
      ),
    );
  }
}
