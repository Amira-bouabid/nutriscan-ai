import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.sage, brightness: b).copyWith(
    surface: dark ? AppColors.forest : AppColors.cream,
    primary: dark ? AppColors.mint : AppColors.sage,
    onPrimary: dark ? AppColors.forest : Colors.white,
    secondary: AppColors.peach,
    onSecondary: AppColors.forest,
    surfaceContainerHighest: dark ? AppColors.forestSurface : AppColors.creamSurface,
  );
  final text = GoogleFonts.manropeTextTheme(ThemeData(brightness: b).textTheme).apply(
      bodyColor: dark ? AppColors.cream : AppColors.forest, displayColor: dark ? AppColors.cream : AppColors.forest);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text,
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerHighest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.peach,
        foregroundColor: AppColors.forest,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? AppColors.forestSurface : AppColors.creamSurface,
      indicatorColor: dark ? AppColors.sage : AppColors.mint,
      labelTextStyle: WidgetStatePropertyAll(text.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide.none,
      backgroundColor: dark ? AppColors.forestSurface : AppColors.creamSurface,
      selectedColor: dark ? AppColors.sage : AppColors.mint,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
    ),
  );
}
