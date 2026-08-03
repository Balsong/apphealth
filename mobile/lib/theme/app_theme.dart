import 'package:flutter/material.dart';

abstract class AppColors {
  static const Color primary = Color(0xFF2F7DF6);
  static const Color primaryShadow = Color(0x4D2F7DF6);
  static const Color background = Color(0xFFF2F3F5);
  static const Color backgroundAlt = Color(0xFFF4F6F9);
  static const Color dark = Color(0xFF0B0B0F);
  static const Color card = Colors.white;
  static const Color textPrimary = Color(0xFF0B0B0F);
  static const Color textSecondary = Color(0x8C3C3C43);
  static const Color textTertiary = Color(0x733C3C43);
  static const Color separator = Color(0x1F3C3C43);
  static const Color green = Color(0xFF23B26D);
  static const Color greenBright = Color(0xFF23E08A);
  static const Color orange = Color(0xFFF0843C);
  static const Color red = Color(0xFFFF453A);
  static const Color liveBg = Color(0xFF14161A);
  static const Color skeleton = Color(0xFF5AA0FF);

  // Dark mode variants
  static const Color darkBackground = Color(0xFF0B0D12);
  static const Color darkCard = Color(0xFF161B24);
  static const Color darkTextPrimary = Color(0xFFEEF0F5);
  static const Color darkTextSecondary = Color(0x8CEEF0F5);
  static const Color darkSeparator = Color(0x1FEEF0F5);
}

abstract class AppRadius {
  static const double button = 16;
  static const double cardSm = 14;
  static const double card = 18;
  static const double cardLg = 24;
  static const double icon = 11;
  static const double iconLg = 15;
  static const double chip = 8;
}

abstract class AppTextStyles {
  static const TextStyle display = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.64,
    color: AppColors.textPrimary,
  );

  static const TextStyle title = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.56,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleMd = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.44,
    color: AppColors.textPrimary,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodySemibold = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static const TextStyle captionBold = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  static const TextStyle button = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
}

ThemeData appTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.light(
      primary: AppColors.primary,
      surface: AppColors.card,
      surfaceContainerHighest: AppColors.background,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: '.SF Pro Display',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}

ThemeData appDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      primary: AppColors.primary,
      surface: AppColors.darkCard,
      surfaceContainerHighest: AppColors.darkBackground,
    ),
    scaffoldBackgroundColor: AppColors.darkBackground,
    fontFamily: '.SF Pro Display',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}

// Helper to get card color based on theme
Color cardColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? AppColors.darkCard
      : Colors.white;
}

Color bgColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? AppColors.darkBackground
      : AppColors.background;
}

Color textPrimary(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? AppColors.darkTextPrimary
      : AppColors.textPrimary;
}

Color textSecondaryColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? AppColors.darkTextSecondary
      : AppColors.textSecondary;
}

Color separatorColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? AppColors.darkSeparator
      : AppColors.separator;
}
