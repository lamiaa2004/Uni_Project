import 'package:flutter/material.dart';

class GoColors {
  const GoColors._();

  static const Color backgroundColor = Color(0xFFF4F7FA);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color activeBusCard = Color(0xFF0A2540);
  static const Color offlineBusCard = Color(0xFFE2E8F0);
  static const Color routeAccent = Color(0xFF00D4B2);
  static const Color liveGreen = Color(0xFF10B981);
  static const Color alertRed = Color(0xFFEF4444);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textOnNavy = Color(0xFFF8FAFC);
}

class GoTheme {
  const GoTheme._();

  static ThemeData get lightTheme {
    final ColorScheme colorScheme = const ColorScheme.light(
      primary: GoColors.activeBusCard,
      onPrimary: GoColors.textOnNavy,
      secondary: GoColors.routeAccent,
      onSecondary: GoColors.textPrimary,
      error: GoColors.alertRed,
      onError: GoColors.textOnNavy,
      surface: GoColors.surfaceColor,
      onSurface: GoColors.textPrimary,
    );

    final TextTheme textTheme = const TextTheme(
      displayLarge: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 57,
        fontWeight: FontWeight.w700,
        height: 1.12,
      ),
      displayMedium: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 45,
        fontWeight: FontWeight.w700,
        height: 1.16,
      ),
      displaySmall: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.20,
      ),
      headlineLarge: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.22,
      ),
      headlineMedium: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.24,
      ),
      headlineSmall: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      titleLarge: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.27,
      ),
      titleMedium: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.50,
      ),
      titleSmall: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.43,
      ),
      bodyLarge: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.50,
      ),
      bodyMedium: TextStyle(
        color: GoColors.textSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        color: GoColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.40,
      ),
      labelLarge: TextStyle(
        color: GoColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.43,
      ),
      labelMedium: TextStyle(
        color: GoColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.33,
      ),
      labelSmall: TextStyle(
        color: GoColors.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.27,
      ),
    );

    return ThemeData.light().copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: GoColors.backgroundColor,
      canvasColor: GoColors.backgroundColor,
      primaryColor: GoColors.activeBusCard,
      cardColor: GoColors.surfaceColor,
      dividerColor: GoColors.offlineBusCard,
      splashColor: GoColors.routeAccent.withValues(alpha: 0.12),
      highlightColor: GoColors.routeAccent.withValues(alpha: 0.08),
      appBarTheme: const AppBarTheme(
        backgroundColor: GoColors.backgroundColor,
        foregroundColor: GoColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: GoColors.textPrimary),
        titleTextStyle: TextStyle(
          color: GoColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: GoColors.surfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: GoColors.offlineBusCard.withValues(alpha: 0.75),
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: GoColors.surfaceColor,
        modalBackgroundColor: GoColors.surfaceColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      textTheme: textTheme,
      iconTheme: const IconThemeData(
        color: GoColors.textPrimary,
        size: 24,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GoColors.activeBusCard,
          foregroundColor: GoColors.textOnNavy,
          disabledBackgroundColor: GoColors.offlineBusCard,
          disabledForegroundColor: GoColors.textSecondary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: GoColors.activeBusCard,
          foregroundColor: GoColors.textOnNavy,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: GoColors.textPrimary,
          side: const BorderSide(color: GoColors.offlineBusCard),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: GoColors.surfaceColor,
        hintStyle: const TextStyle(color: GoColors.textSecondary),
        labelStyle: const TextStyle(color: GoColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: GoColors.offlineBusCard.withValues(alpha: 0.9),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: GoColors.offlineBusCard.withValues(alpha: 0.9),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: GoColors.routeAccent,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: GoColors.alertRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: GoColors.alertRed,
            width: 1.5,
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: GoColors.surfaceColor,
        selectedItemColor: GoColors.activeBusCard,
        unselectedItemColor: GoColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: GoColors.offlineBusCard.withValues(alpha: 0.65),
        selectedColor: GoColors.routeAccent.withValues(alpha: 0.16),
        disabledColor: GoColors.offlineBusCard.withValues(alpha: 0.4),
        labelStyle: const TextStyle(color: GoColors.textPrimary),
        secondaryLabelStyle: const TextStyle(color: GoColors.textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: GoColors.liveGreen,
        linearTrackColor: GoColors.offlineBusCard,
        circularTrackColor: GoColors.offlineBusCard,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: GoColors.surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        titleTextStyle: const TextStyle(
          color: GoColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: GoColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: GoColors.activeBusCard,
        contentTextStyle: const TextStyle(
          color: GoColors.textOnNavy,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: GoColors.routeAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}