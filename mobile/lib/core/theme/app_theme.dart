import 'package:flutter/material.dart';
import 'app_tokens.dart';

class AppTheme {
  AppTheme._();

  // ── Explicit colour scheme (light) ────────────────────────────────────────
  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    // brand
    primary: AppTokens.brand,
    onPrimary: Colors.white,
    primaryContainer: AppTokens.tintLight,
    onPrimaryContainer: AppTokens.brandDark,
    // secondary
    secondary: Color(0xFF3B82F6),
    onSecondary: Colors.white,
    secondaryContainer: AppTokens.tintMid,
    onSecondaryContainer: AppTokens.brandDark,
    // surfaces
    surface: AppTokens.surface,
    onSurface: AppTokens.textPrimary,
    surfaceContainerHighest: AppTokens.canvas,
    onSurfaceVariant: AppTokens.textSecond,
    // error
    error: AppTokens.statusRed,
    onError: Colors.white,
    errorContainer: AppTokens.statusRedBg,
    onErrorContainer: AppTokens.statusRed,
    // outline
    outline: AppTokens.border,
    outlineVariant: AppTokens.divider,
  );

  static final light = _buildTheme(_lightScheme);

  // ── Dark (keep seed-based for now; can be hand-crafted later) ─────────────
  static final dark = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: AppTokens.brand,
    brightness: Brightness.dark,
  ).copyWith(
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    cardTheme: CardThemeData(
      color: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: AppTokens.card),
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
  );

  // ── Builder ───────────────────────────────────────────────────────────────
  static ThemeData _buildTheme(ColorScheme cs) => ThemeData(
        useMaterial3: true,
        colorScheme: cs,
        scaffoldBackgroundColor: AppTokens.canvas,

        // ── App bar ─────────────────────────────────────────────────────────
        appBarTheme: const AppBarTheme(
          backgroundColor: AppTokens.brand,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          shadowColor: AppTokens.brandDark,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          iconTheme: IconThemeData(color: Colors.white),
          actionsIconTheme: IconThemeData(color: Colors.white),
        ),

        // ── Cards ────────────────────────────────────────────────────────────
        cardTheme: CardThemeData(
          color: AppTokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppTokens.card,
            side: const BorderSide(color: AppTokens.border),
          ),
          elevation: 0,
          margin: EdgeInsets.zero,
        ),

        // ── Navigation bar (mobile bottom bar) ───────────────────────────────
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppTokens.brand,
          indicatorColor: AppTokens.tintLight,
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: AppTokens.brandDark);
            }
            return const IconThemeData(color: Colors.white);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white);
            }
            return const TextStyle(
                fontSize: 11, color: Colors.white, fontWeight: FontWeight.w500);
          }),
          surfaceTintColor: Colors.transparent,
          shadowColor: AppTokens.brandDark,
          elevation: 1,
        ),

        // ── Navigation rail (desktop) ─────────────────────────────────────────
        navigationRailTheme: const NavigationRailThemeData(
          backgroundColor: AppTokens.surface,
          indicatorColor: AppTokens.tintLight,
          selectedIconTheme: IconThemeData(color: AppTokens.brand),
          unselectedIconTheme: IconThemeData(color: AppTokens.textSecond),
          selectedLabelTextStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTokens.brand),
          unselectedLabelTextStyle:
              TextStyle(fontSize: 12, color: AppTokens.textSecond),
          elevation: 0,
        ),

        // ── Filled button ─────────────────────────────────────────────────────
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppTokens.brand,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: AppTokens.button),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),

        // ── Outlined button ───────────────────────────────────────────────────
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTokens.brand,
            side: const BorderSide(color: AppTokens.brand),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: AppTokens.button),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),

        // ── Text button ───────────────────────────────────────────────────────
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppTokens.brand,
            textStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),

        // ── Input fields ──────────────────────────────────────────────────────
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppTokens.surface,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: AppTokens.sp16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: AppTokens.input,
            borderSide: const BorderSide(color: AppTokens.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppTokens.input,
            borderSide: const BorderSide(color: AppTokens.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppTokens.input,
            borderSide: const BorderSide(color: AppTokens.brand, width: 2),
          ),
          labelStyle: const TextStyle(color: AppTokens.textSecond),
          hintStyle: const TextStyle(color: AppTokens.textSecond),
        ),

        // ── Chips ─────────────────────────────────────────────────────────────
        chipTheme: ChipThemeData(
          backgroundColor: AppTokens.canvas,
          selectedColor: AppTokens.tintLight,
          checkmarkColor: AppTokens.brand,
          labelStyle:
              const TextStyle(fontSize: 13, color: AppTokens.textPrimary),
          side: const BorderSide(color: AppTokens.border),
          shape: RoundedRectangleBorder(borderRadius: AppTokens.chip),
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.sp12, vertical: AppTokens.sp4),
        ),

        // ── Floating action button ────────────────────────────────────────────
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppTokens.brand,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: StadiumBorder(),
        ),

        // ── List tiles ────────────────────────────────────────────────────────
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(
              horizontal: AppTokens.sp16, vertical: AppTokens.sp8),
        ),

        // ── Dividers ──────────────────────────────────────────────────────────
        dividerTheme: const DividerThemeData(
            color: AppTokens.divider, space: 1, thickness: 1),

        // ── Progress indicator ────────────────────────────────────────────────
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: AppTokens.brand,
          linearMinHeight: 4,
        ),

        // ── Text theme ────────────────────────────────────────────────────────
        textTheme: const TextTheme(
          displaySmall: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppTokens.textPrimary),
          headlineMedium: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppTokens.textPrimary),
          headlineSmall: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppTokens.textPrimary),
          titleLarge: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTokens.textPrimary),
          titleMedium: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTokens.textPrimary),
          titleSmall: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTokens.textPrimary),
          bodyLarge: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: AppTokens.textPrimary),
          bodyMedium: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppTokens.textPrimary),
          bodySmall: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppTokens.textSecond),
          labelLarge: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTokens.textSecond),
          labelMedium: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTokens.textSecond),
          labelSmall: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppTokens.textSecond,
              letterSpacing: 0.3),
        ),
      );
}
