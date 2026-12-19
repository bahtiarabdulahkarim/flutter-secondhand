import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Token geometri agar komponen memakai skala radius dan spacing yang konsisten.
class AppRadii {
  AppRadii._();

  static const double tight = 2;
  static const double control = 4;
  static const double dialog = 8;
  static const double pill = 999;
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

// Palet warna Obsidian Atelier (gelap) dan versi terang "Ivory Atelier".
class AppPalette {
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color gold;
  final Color goldLight;
  final Color goldDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color error;
  final Color success;
  final Color hairline;
  final Color hairlineStrong;
  final Color hairlineGold;
  final Color hairlineGoldStrong;
  final Color goldTint;

  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.gold,
    required this.goldLight,
    required this.goldDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.error,
    required this.success,
    required this.hairline,
    required this.hairlineStrong,
    required this.hairlineGold,
    required this.hairlineGoldStrong,
    required this.goldTint,
  });

  // Sesuai DESIGN.md
  static const AppPalette dark = AppPalette(
    canvas: Color(0xFF080B10),
    surface: Color(0xFF0E131B),
    surfaceElevated: Color(0xFF161D26),
    gold: Color(0xFFC6A45B),
    goldLight: Color(0xFFD8BC79),
    goldDark: Color(0xFF9F803A),
    textPrimary: Color(0xFFF4F0E8),
    textSecondary: Color(0xFFE8E2D5),
    textMuted: Color(0xFF8C93A0),
    error: Color(0xFFFFB4AB),
    success: Color(0xFF8FCB9B),
    hairline: Color(0x14F4F0E8),
    hairlineStrong: Color(0x1FF4F0E8),
    hairlineGold: Color(0x2EC6A45B),
    hairlineGoldStrong: Color(0x40C6A45B),
    goldTint: Color(0x1FC6A45B),
  );

  // Versi terang: kanvas gading hangat, aksen emas lebih gelap agar kontras
  static const AppPalette light = AppPalette(
    canvas: Color(0xFFF7F4ED),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEFEAE0),
    gold: Color(0xFF806016),
    goldLight: Color(0xFF765A16),
    goldDark: Color(0xFF7A5F1F),
    textPrimary: Color(0xFF17140D),
    textSecondary: Color(0xFF3B362C),
    textMuted: Color(0xFF6B665B),
    error: Color(0xFFB3261E),
    success: Color(0xFF2F7D4D),
    hairline: Color(0x1A17140D),
    hairlineStrong: Color(0x2917140D),
    hairlineGold: Color(0x59806016),
    hairlineGoldStrong: Color(0x80806016),
    goldTint: Color(0x1F806016),
  );
}

// Akses warna aktif. Nilai mengikuti mode terang/gelap yang sedang dipakai.
class AppColors {
  AppColors._();

  static bool isDark = true;

  static AppPalette get _p => isDark ? AppPalette.dark : AppPalette.light;

  static Color get canvas => _p.canvas;
  static Color get surface => _p.surface;
  static Color get surfaceElevated => _p.surfaceElevated;
  static Color get gold => _p.gold;
  static Color get goldLight => _p.goldLight;
  static Color get goldDark => _p.goldDark;
  static Color get textPrimary => _p.textPrimary;
  static Color get textSecondary => _p.textSecondary;
  static Color get textMuted => _p.textMuted;
  static Color get error => _p.error;
  static Color get success => _p.success;
  static Color get hairline => _p.hairline;
  static Color get hairlineStrong => _p.hairlineStrong;
  static Color get hairlineGold => _p.hairlineGold;
  static Color get hairlineGoldStrong => _p.hairlineGoldStrong;
  static Color get goldTint => _p.goldTint;
}

class AppText {
  AppText._();

  static TextStyle display(double size, {FontWeight? weight, Color? color}) {
    return GoogleFonts.syne(
      fontSize: size,
      fontWeight: weight ?? FontWeight.w700,
      letterSpacing: -0.01 * size,
      height: 1.2,
      color: color ?? AppColors.textPrimary,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight? weight,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight ?? FontWeight.w400,
      letterSpacing: 0.01 * size,
      height: height ?? 1.5,
      color: color ?? AppColors.textPrimary,
    );
  }

  // Label dibuat sedikit lebih besar dan spasinya lebih terkendali
  // agar tetap terbaca pada badge, metadata, dan label bagian.
  static TextStyle label({Color? color}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.03 * 12,
      height: 1.45,
      color: color ?? AppColors.textMuted,
    );
  }

  // label-numeric-lg: angka harga
  static TextStyle price({double size = 22, Color? color}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.01 * size,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color ?? AppColors.gold,
    );
  }
}

class AtelierTheme {
  AtelierTheme._();

  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);

  static ThemeData get light => _build(AppPalette.light, Brightness.light);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);

    TextStyle display(double size, FontWeight weight) => GoogleFonts.syne(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: -0.01 * size,
      height: 1.2,
      color: p.textPrimary,
    );

    TextStyle body(double size, {FontWeight? weight, Color? color}) =>
        GoogleFonts.plusJakartaSans(
          fontSize: size,
          fontWeight: weight ?? FontWeight.w400,
          letterSpacing: 0.01 * size,
          color: color ?? p.textPrimary,
        );

    final plusJakarta = GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(bodyColor: p.textPrimary, displayColor: p.textPrimary);

    final textTheme = plusJakarta.copyWith(
      displayLarge: display(56, FontWeight.w700),
      displayMedium: display(40, FontWeight.w700),
      displaySmall: display(32, FontWeight.w700),
      headlineLarge: display(32, FontWeight.w600),
      headlineMedium: display(24, FontWeight.w600),
      headlineSmall: display(20, FontWeight.w600),
      titleLarge: body(18, weight: FontWeight.w600),
      titleMedium: body(16, weight: FontWeight.w600),
      bodyLarge: body(16),
      bodyMedium: body(14),
      bodySmall: body(13),
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.gold,
      onPrimary: p.canvas,
      primaryContainer: p.goldTint,
      onPrimaryContainer: p.goldLight,
      secondary: p.goldLight,
      onSecondary: p.canvas,
      secondaryContainer: p.surfaceElevated,
      onSecondaryContainer: p.textSecondary,
      error: p.error,
      onError: p.canvas,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textMuted,
      outline: p.hairlineStrong,
      outlineVariant: p.hairline,
      surfaceContainerLowest: p.canvas,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surfaceElevated,
      surfaceContainerHighest: p.surfaceElevated,
    );

    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control));

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      cardColor: p.surface,
      dividerColor: p.hairline,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: p.textSecondary),
        titleTextStyle: display(20, FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: body(14, color: p.textMuted),
        labelStyle: body(14, color: p.textMuted),
        floatingLabelStyle: body(13, color: p.gold),
        border: border(p.hairlineStrong),
        enabledBorder: border(p.hairlineStrong),
        focusedBorder: border(p.gold),
        errorBorder: border(p.error),
        focusedErrorBorder: border(p.error, width: 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.gold,
          foregroundColor: p.canvas,
          disabledBackgroundColor: p.surfaceElevated,
          disabledForegroundColor: p.textMuted,
          minimumSize: const Size(64, 48),
          shape: shape,
          textStyle: body(14, weight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.gold,
          foregroundColor: p.canvas,
          elevation: 0,
          minimumSize: const Size(64, 48),
          shape: shape,
          textStyle: body(14, weight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.textPrimary,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: p.hairlineGoldStrong),
          shape: shape,
          textStyle: body(14, weight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.textSecondary,
          textStyle: body(14, weight: FontWeight.w500),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: p.textSecondary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.gold,
        foregroundColor: p.canvas,
        elevation: 0,
        shape: shape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.goldTint,
        labelStyle: body(13, color: p.textMuted),
        secondaryLabelStyle: body(13, color: p.goldLight),
        side: BorderSide(color: p.hairline),
        shape: shape,
        showCheckmark: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surfaceElevated,
        contentTextStyle: body(14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(color: p.hairlineGoldStrong),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.gold : p.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.goldTint
              : p.surfaceElevated,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: p.goldTint,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? p.gold : p.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => body(
            12,
            weight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? p.gold : p.textMuted,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.goldTint,
        selectedIconTheme: IconThemeData(color: p.gold),
        unselectedIconTheme: IconThemeData(color: p.textMuted),
        selectedLabelTextStyle: body(12, weight: FontWeight.w700, color: p.gold),
        unselectedLabelTextStyle: body(12, color: p.textMuted),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.gold),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: p.gold,
        textColor: p.textPrimary,
      ),
    );
  }
}
