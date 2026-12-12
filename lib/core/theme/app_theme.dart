import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    surface: AppColors.background,
    onSurface: AppColors.text,
    error: AppColors.warning,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'HindSiliguri',
    listTileTheme: const ListTileThemeData(
      titleTextStyle: TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: AppColors.text),
      subtitleTextStyle: TextStyle(
          fontFamily: 'HindSiliguri', fontSize: 13, color: AppColors.secondaryText),
    ),
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.primarySoft,
    ),
  );
}
