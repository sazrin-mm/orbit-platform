import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'orbit_colors.dart';

/// Central typographic styles for the ORBIT platform.
///
/// Headings, section titles, and key figures use [GoogleFonts.outfit].
/// Functional UI, navigation, forms, and tables use [GoogleFonts.publicSans].
class OrbitTypography {
  OrbitTypography._();

  // ---------------------------------------------------------------------------
  // Key Figures & Display (Outfit)
  // ---------------------------------------------------------------------------
  /// Hero KPI number display (e.g. 1,060, RM 113,600)
  static TextStyle kpiValue({
    Color color = OrbitColors.textPrimary,
    double fontSize = 32,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: -0.8,
      height: 1.1,
    );
  }

  /// Large page or hero title
  static TextStyle pageTitle({
    Color color = OrbitColors.textPrimary,
  }) {
    return GoogleFonts.outfit(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: -0.5,
      height: 1.2,
    );
  }

  /// Section Card title
  static TextStyle sectionTitle({
    Color color = OrbitColors.textPrimary,
  }) {
    return GoogleFonts.outfit(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: color,
      letterSpacing: -0.2,
      height: 1.3,
    );
  }

  /// Subsection / Widget title
  static TextStyle subsectionTitle({
    Color color = OrbitColors.textPrimary,
  }) {
    return GoogleFonts.outfit(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: color,
      letterSpacing: -0.1,
    );
  }

  // ---------------------------------------------------------------------------
  // Functional UI & Body (Public Sans)
  // ---------------------------------------------------------------------------
  /// Navigation item text
  static TextStyle navigationLabel({
    Color color = OrbitColors.sidebarTextMuted,
    bool isActive = false,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 13.5,
      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
      color: color,
      letterSpacing: 0.1,
    );
  }

  /// Navigation group header
  static TextStyle navigationGroupHeader({
    Color color = OrbitColors.sidebarTextMuted,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: color.withValues(alpha: 0.7),
      letterSpacing: 0.8,
    );
  }

  /// Table header text
  static TextStyle tableHeader({
    Color color = OrbitColors.textMuted,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: color,
      letterSpacing: 0.2,
    );
  }

  /// Table cell text
  static TextStyle tableCell({
    Color color = OrbitColors.textPrimary,
    bool isBold = false,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 13.5,
      fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
      color: color,
      letterSpacing: 0,
    );
  }

  /// Standard body text
  static TextStyle body({
    Color color = OrbitColors.textSecondary,
    FontWeight fontWeight = FontWeight.w400,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 14.5,
      fontWeight: fontWeight,
      color: color,
      height: 1.45,
    );
  }

  /// Small body / secondary text
  static TextStyle bodySmall({
    Color color = OrbitColors.textMuted,
    FontWeight fontWeight = FontWeight.w400,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 13,
      fontWeight: fontWeight,
      color: color,
      height: 1.4,
    );
  }

  /// Status badge / pill text
  static TextStyle badge({
    Color color = OrbitColors.textPrimary,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 11.5,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: 0.1,
    );
  }

  /// Form input / search text
  static TextStyle input({
    Color color = OrbitColors.textPrimary,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: color,
    );
  }

  /// Button label
  static TextStyle button({
    Color color = Colors.white,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 14,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: 0.1,
    );
  }

  /// Metadata / subtle caption
  static TextStyle caption({
    Color color = OrbitColors.textMuted,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: color,
    );
  }

  /// Candidate/Item ID tag (monospace or tabular-style tracking)
  static TextStyle identifierTag({
    Color color = OrbitColors.textMuted,
  }) {
    return GoogleFonts.publicSans(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: color,
      letterSpacing: 0.5,
    );
  }
}
