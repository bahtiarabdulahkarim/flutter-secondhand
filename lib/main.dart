import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'intro_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const AutoMarketApp());
}

// Pengatur mode tampilan (gelap / terang).
class AppTheme {
  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(
    ThemeMode.dark,
  );

  static bool get isDark => mode.value == ThemeMode.dark;

  static void toggle() => setDark(!isDark);

  static void setDark(bool dark) {
    AppColors.isDark = dark;
    mode.value = dark ? ThemeMode.dark : ThemeMode.light;

    // ValueListenableBuilder pada AutoMarketApp membangun ulang MaterialApp
    // saat mode berubah; tidak perlu memaksa rebuild seluruh Element tree.
  }
}

class AutoMarketApp extends StatelessWidget {
  const AutoMarketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (context, currentMode, child) {
        return MaterialApp(
          title: 'SecondHand',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          themeAnimationDuration: Duration.zero,
          theme: AtelierTheme.light,
          darkTheme: AtelierTheme.dark,
          home: const IntroScreen(),
        );
      },
    );
  }
}

// Tombol ganti mode terang / gelap yang dipakai di berbagai halaman.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (context, mode, _) {
        final dark = mode == ThemeMode.dark;

        return IconButton(
          tooltip: dark ? 'Mode terang' : 'Mode gelap',
          onPressed: AppTheme.toggle,
          icon: Icon(
            dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
        );
      },
    );
  }
}
