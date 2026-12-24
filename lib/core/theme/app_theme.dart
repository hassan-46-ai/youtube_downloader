import 'package:flutter/material.dart';

/// Clipstream palette: deep navy surfaces with a cyan accent.
class AppColors {
  const AppColors._();

  static const background = Color(0xFF0A1220);
  static const navBar = Color(0xFF0C1524);
  static const card = Color(0xFF101B2B);
  static const cardHigh = Color(0xFF15233A);
  static const inset = Color(0xFF0B1424);
  static const border = Color(0xFF1E2E44);
  static const selected = Color(0xFF12293D);

  static const cyan = Color(0xFF5CE5FB);
  static const blue = Color(0xFF4DA3FF);
  static const onCyan = Color(0xFF06222B);
  static const muted = Color(0xFF8CA0B8);

  static const success = Color(0xFF2ECC8F);
  static const successBackground = Color(0xFF16352E);
  static const danger = Color(0xFFFF6B6B);

  static const gradient = LinearGradient(
    colors: [cyan, blue],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.cyan,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.cyan,
      onPrimary: AppColors.onCyan,
      primaryContainer: const Color(0xFF12394A),
      onPrimaryContainer: AppColors.cyan,
      secondary: AppColors.blue,
      surface: AppColors.background,
      onSurface: Colors.white,
      onSurfaceVariant: AppColors.muted,
      surfaceContainer: AppColors.card,
      surfaceContainerHigh: AppColors.cardHigh,
      surfaceContainerHighest: const Color(0xFF1A2B44),
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.cyan.withValues(alpha: 0.18),
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inset,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.cyan,
        linearTrackColor: AppColors.border,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.cardHigh,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.cardHigh,
        contentTextStyle: const TextStyle(color: Colors.white),
        actionTextColor: AppColors.cyan,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
