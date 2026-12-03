import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// EduFlow "Academy OS" design tokens.
///
/// Brand pink `#ED1965`, a white canvas, soft pink surfaces and a dark
/// neutral ink. Type pairs Montserrat (display) with Nunito Sans (body).
abstract final class AppColors {
  // Brand
  static const accent = Color(0xFFED1965);
  static const accent2 = Color(0xFFEF3074);
  static const accentDark = Color(0xFFD3004C);
  static const accentInk = Color(0xFFFFFFFF);
  static const brand = accent;

  // Pink shades
  static const pink100 = Color(0xFFFDE8F0);
  static const pink200 = Color(0xFFFBD1E0);
  static const pink300 = Color(0xFFFABAD1);
  static const pink400 = Color(0xFFF8A3C1);

  // Canvas & surfaces
  static const background = Color(0xFFFFFFFF);
  static const backgroundTop = Color(0xFFFDE8F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF5F5F5);
  static const surfaceTint = Color(0xFFFDE8F0);

  // Legacy aliases still used by the role screens.
  static const paper = background;
  static const paper2 = surface;
  static const paper3 = surfaceMuted;

  // Type & lines
  static const ink = Color(0xFF171717);
  static const ink2 = Color(0xFF444444);
  static const muted = Color(0xFF777777);
  static const line = Color(0xFFE5E5E5);
  static const lineStrong = Color(0xFFD4D4D4);

  // Soft accent tints
  static const accentSoft = Color(0xFFFDE8F0);
  static const accentTint = Color(0xFFFBD1E0);

  // Semantic
  static const positive = Color(0xFF0B8F63);
  static const positiveSoft = Color(0xFFE6F7F0);
  static const caution = Color(0xFFB26A00);
  static const cautionSoft = Color(0xFFFFF3E0);
  static const negative = Color(0xFFD7263D);
  static const negativeSoft = Color(0xFFFDE8EC);
  static const info = Color(0xFF0B63E5);
  static const infoSoft = Color(0xFFE9F1FE);
  static const neutral = Color(0xFF6B6B6B);
  static const neutralSoft = Color(0xFFF5F5F5);

  // Data visualisation
  static const chartBlue = Color(0xFF026AFA);
  static const chartMint = Color(0xFF21DEA4);
  static const chartPink = Color(0xFFEF3074);
  static const chartPurple = Color(0xFFAB54FB);
  static const chartOrange = Color(0xFFFBA305);
  static const chartSky = Color(0xFF5AB0FF);

  // Legacy names, kept so every screen shares the same palette.
  static const primary = accent;
  static const primaryDark = accentDark;
  static const secondary = neutral;
  static const success = positive;
  static const warning = caution;
  static const danger = negative;
  static const infoTint = infoSoft;
  static const secondaryTint = neutralSoft;
  static const successTint = positiveSoft;
  static const warningTint = cautionSoft;
  static const dangerTint = negativeSoft;
}

/// Bundled type pairing: Montserrat for display, Nunito Sans for reading.
abstract final class AppFonts {
  static const display = 'Montserrat';
  static const body = 'NunitoSans';
  static const outlier = 'Montserrat';
}

/// One spacing rhythm for every screen.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double hero = 28;
  static const double pill = 999;
}

abstract final class AppShadows {
  static const soft = [
    BoxShadow(
      color: Color(0x14141414),
      blurRadius: 26,
      offset: Offset(0, 10),
    ),
  ];
  static const lifted = [
    BoxShadow(
      color: Color(0x1E1E1E1E),
      blurRadius: 34,
      offset: Offset(0, 16),
    ),
  ];
}

/// A small, deliberate type scale.
abstract final class AppTextStyles {
  static const display = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 29,
    fontWeight: FontWeight.w800,
    height: 1.16,
    letterSpacing: -1,
    color: AppColors.ink,
  );
  static const heading = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.8,
    color: AppColors.ink,
  );
  static const title = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.5,
    color: AppColors.ink,
  );
  static const section = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.35,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.55,
    color: AppColors.ink2,
  );
  static const bodyStrong = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AppColors.ink,
  );
  static const caption = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.muted,
    height: 1.45,
  );
  static const micro = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    color: AppColors.muted,
  );
  static const number = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.05,
    letterSpacing: -1.2,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const amount = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    height: 1.05,
    letterSpacing: -1.4,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

abstract final class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: AppColors.accent,
      onPrimary: AppColors.accentInk,
      primaryContainer: AppColors.accentSoft,
      onPrimaryContainer: AppColors.accentDark,
      secondary: AppColors.ink,
      onSecondary: AppColors.accentInk,
      secondaryContainer: AppColors.pink100,
      onSecondaryContainer: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.negative,
      onError: AppColors.accentInk,
      outline: AppColors.line,
      outlineVariant: AppColors.lineStrong,
    );

    const textTheme = TextTheme(
      displayLarge: AppTextStyles.display,
      displayMedium: AppTextStyles.heading,
      displaySmall: AppTextStyles.title,
      headlineLarge: AppTextStyles.heading,
      headlineMedium: AppTextStyles.title,
      headlineSmall: AppTextStyles.section,
      titleLarge: AppTextStyles.section,
      titleMedium: TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
        height: 1.3,
      ),
      titleSmall: TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink2,
      ),
      bodyLarge: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 15,
        color: AppColors.ink,
        height: 1.55,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 13.5,
        color: AppColors.ink2,
        height: 1.55,
      ),
      bodySmall: AppTextStyles.caption,
      labelLarge: TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      labelMedium: TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.muted,
      ),
      labelSmall: AppTextStyles.micro,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      fontFamily: AppFonts.body,
      textTheme: textTheme,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      splashFactory: InkSparkle.splashFactory,
      iconTheme: const IconThemeData(color: AppColors.ink2, size: 22),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.ink, size: 22),
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.display,
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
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
            fontFamily: AppFonts.display,
            fontSize: 10.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.accentDark
                : AppColors.muted,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: const Color(0xFF171717),
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: AppColors.line, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.negative),
        ),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.accentDark,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.muted,
          fontSize: 13.5,
        ),
        helperStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.muted,
          fontSize: 11.5,
        ),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentInk,
          disabledBackgroundColor: AppColors.pink100,
          disabledForegroundColor: AppColors.muted,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shadowColor: const Color(0xFF171717),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          textStyle: const TextStyle(
            fontFamily: AppFonts.display,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.line),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          textStyle: const TextStyle(
            fontFamily: AppFonts.display,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: const TextStyle(
            fontFamily: AppFonts.display,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.all(AppColors.surface),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        side: const BorderSide(color: AppColors.line),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.ink2,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        iconColor: AppColors.ink2,
        textColor: AppColors.ink,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.muted,
          height: 1.4,
        ),
        dense: false,
        minLeadingWidth: 20,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        space: 1,
        thickness: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.hero),
        ),
        titleTextStyle: AppTextStyles.title,
        contentTextStyle: AppTextStyles.body,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: true,
        dragHandleColor: AppColors.lineStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.hero),
          ),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.ink,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.accent,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: AppColors.pink200,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.pink100,
        circularTrackColor: AppColors.pink100,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: AppColors.pink200,
        selectionHandleColor: AppColors.accent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
