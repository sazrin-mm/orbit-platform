import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'orbit_colors.dart';
import 'orbit_spacing.dart';

/// Central theme configuration for the ORBIT platform.
class OrbitTheme {
  OrbitTheme._();

  /// Single centralized typography scale (exactly 25% increase).
  static const double typographyScale = 1.25;

  /// Centralized builder applying the 25% typography scale across the application.
  static Widget textScaleBuilder(BuildContext context, Widget? child) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(typographyScale),
      ),
      child: child ?? const SizedBox.shrink(),
    );
  }

  /// Primary enterprise light theme for ORBIT.
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: OrbitColors.background,
      primaryColor: OrbitColors.blueHorizon,
      colorScheme: const ColorScheme.light(
        primary: OrbitColors.blueHorizon,
        secondary: OrbitColors.tealIlluminate,
        error: OrbitColors.critical,
        surface: OrbitColors.surface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onError: Colors.white,
        onSurface: OrbitColors.textPrimary,
      ),
      textTheme: GoogleFonts.publicSansTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        displayMedium: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        headlineSmall: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: GoogleFonts.outfit(
          color: OrbitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: GoogleFonts.publicSans(
          color: OrbitColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.publicSans(
          color: OrbitColors.textSecondary,
        ),
        bodySmall: GoogleFonts.publicSans(
          color: OrbitColors.textMuted,
        ),
      ),
      cardTheme: const CardThemeData(
        color: OrbitColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: OrbitColors.border, width: 1),
          borderRadius: OrbitSpacing.borderRadiusLg,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: OrbitColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: OrbitColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.md,
          vertical: OrbitSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: OrbitSpacing.borderRadiusMd,
          borderSide: const BorderSide(color: OrbitColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: OrbitSpacing.borderRadiusMd,
          borderSide: const BorderSide(color: OrbitColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: OrbitSpacing.borderRadiusMd,
          borderSide:
              const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
        ),
        hintStyle: GoogleFonts.publicSans(
          color: OrbitColors.textDisabled,
          fontSize: 13.5,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(OrbitColors.border),
        radius: const Radius.circular(8),
        thickness: WidgetStateProperty.all(6),
      ),
    );
  }
}
