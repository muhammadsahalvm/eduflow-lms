import 'package:flutter/material.dart';

/// Console, paper colourway, translated from frontend/src/tokens.css.
/// Ink is tinted to the logo's near-black; magenta is the one signal.
abstract final class AppColors {
  static const paper = Color(0xFFF7F5F8);
  static const paper2 = Color(0xFFF1EDF2);
  static const paper3 = Color(0xFFE8E3EA);

  static const ink = Color(0xFF18151A);
  static const ink2 = Color(0xFF2A2630);
  static const muted = Color(0xFF6B6470);
  static const line = Color(0xFFD8D2D9);
  static const lineStrong = Color(0xFFA9A2AD);

  static const accent = Color(0xFFD8105A);
  static const accentDark = Color(0xFFB70D4D);
  static const accentInk = Color(0xFFFDF9FB);
  static const accentSoft = Color(0xFFFBE7EF);
  static const brand = Color(0xFFEF1566);

  static const positive = Color(0xFF15724F);
  static const positiveSoft = Color(0xFFE7F3ED);
  static const caution = Color(0xFF8A5A00);
  static const cautionSoft = Color(0xFFFBF0DC);
  static const negative = Color(0xFFB42C3E);
  static const negativeSoft = Color(0xFFFBE8EC);
  static const info = Color(0xFF2F5F9E);
  static const infoSoft = Color(0xFFE8EFF8);
  static const neutral = Color(0xFF4A4550);
  static const neutralSoft = Color(0xFFEAE6EC);

  // Legacy names, kept so every screen shares the same palette.
  static const primary = accent;
  static const primaryDark = accentDark;
  static const secondary = neutral;
  static const background = paper;
  static const surface = paper2;
  static const success = positive;
  static const warning = caution;
  static const danger = negative;
  static const infoTint = infoSoft;
  static const secondaryTint = neutralSoft;
  static const successTint = positiveSoft;
  static const warningTint = cautionSoft;
  static const dangerTint = negativeSoft;
}

abstract final class AppFonts {
  static const display = 'Host Grotesk';
  static const body = display;
  static const outlier = 'Atkinson Hyperlegible Mono';
}

abstract final class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: AppColors.accent,
      onPrimary: AppColors.accentInk,
      primaryContainer: AppColors.accentSoft,
      onPrimaryContainer: AppColors.accent,
      secondary: AppColors.neutral,
      onSecondary: AppColors.accentInk,
      secondaryContainer: AppColors.neutralSoft,
      onSecondaryContainer: AppColors.ink2,
      surface: AppColors.paper2,
      onSurface: AppColors.ink,
      error: AppColors.negative,
      onError: AppColors.accentInk,
      outline: AppColors.lineStrong,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      fontFamily: AppFonts.body,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper2,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.paper2,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.accentSoft,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.muted,
            size: 22,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
            color: states.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.muted,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.paper2,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.lineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.lineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.accent, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.muted),
        helperStyle: const TextStyle(color: AppColors.muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentInk,
          disabledBackgroundColor: AppColors.paper3,
          disabledForegroundColor: AppColors.muted,
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          side: const BorderSide(color: AppColors.lineStrong),
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.line),
        ),
        side: BorderSide.none,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        space: 1,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          color: AppColors.accentInk,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.15,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.2,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.3,
        ),
        bodyLarge: TextStyle(fontSize: 14, color: AppColors.ink, height: 1.5),
        bodyMedium: TextStyle(fontSize: 13, color: AppColors.ink2, height: 1.5),
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppColors.muted,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.muted,
        ),
      ),
    );
  }
}
