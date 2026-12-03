import 'package:flutter/material.dart';

/// Central design tokens for the ORBIT platform.
///
/// Contains brand identity colours, functional semantic status palettes,
/// and executive enterprise neutral surface tones.
class OrbitColors {
  OrbitColors._();

  // ---------------------------------------------------------------------------
  // Brand Identity Colours
  // ---------------------------------------------------------------------------
  /// Primary / Blue Horizon
  static const Color blueHorizon = Color(0xFF19499C);
  static const Color primary = blueHorizon;

  /// Secondary / Teal Illuminate
  static const Color tealIlluminate = Color(0xFF05B6C5);
  static const Color secondary = tealIlluminate;

  /// Critical / Crimson / Danger
  static const Color crimson = Color(0xFFD91B5C);
  static const Color danger = crimson;
  static const Color error = crimson;

  /// AI / MUNIRA / Violet
  static const Color muniraViolet = Color(0xFF904198);
  static const Color violet = muniraViolet;
  static const Color purple = muniraViolet;
  static const Color purpleDeep = Color(0xFF6B21A8);

  /// Sky / Accent
  static const Color sky = Color(0xFF75BEE9);
  static const Color accent = blueHorizon;

  /// Success / Lime
  static const Color lime = Color(0xFFA5CE40);

  /// Warning / Sunset
  static const Color sunset = Color(0xFFFDB816);

  // ---------------------------------------------------------------------------
  // Semantic / Status Palette
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF2E7D32);
  static const Color successText = success;
  static const Color successLight = Color(0xFFF0FDF4);
  static const Color successBg = successLight;
  static const Color successBorder = Color(0xFFBBF7D0);

  static const Color warning = Color(0xFFD97706);
  static const Color warningText = warning;
  static const Color warningLight = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color critical = Color(0xFFD91B5C);
  static const Color criticalLight = Color(0xFFFDF2F4);
  static const Color criticalBorder = Color(0xFFFECDD3);

  static const Color info = Color(0xFF19499C);
  static const Color infoLight = Color(0xFFEFF6FF);
  static const Color infoBorder = Color(0xFFBFDBFE);

  static const Color aiLight = Color(0xFFFAF5FF);
  static const Color aiBorder = Color(0xFFE9D5FF);

  // ---------------------------------------------------------------------------
  // Neutral Surfaces & Typography
  // ---------------------------------------------------------------------------
  /// Clean executive background canvas (Slate 50)
  static const Color background = Color(0xFFF8FAFC);

  /// Pure white card surface
  static const Color surface = Color(0xFFFFFFFF);

  /// Subdued card or table header surface (Slate 100)
  static const Color surfaceSubdued = Color(0xFFF1F5F9);

  /// Hover surface tone
  static const Color surfaceHover = Color(0xFFF8FAFC);

  /// Standard card/divider border (Slate 200)
  static const Color border = Color(0xFFE2E8F0);

  /// Subtle inner borders (Slate 100)
  static const Color borderSubtle = Color(0xFFF1F5F9);

  /// Dark enterprise sidebar background
  static const Color sidebarBackground = Color(0xFF0C1D3B);

  /// Sidebar surface header/footer
  static const Color sidebarSurface = Color(0xFF132A54);

  /// Sidebar border / divider
  static const Color sidebarBorder = Color(0xFF1A3668);

  /// Sidebar inactive text
  static const Color sidebarTextMuted = Color(0xFF94A3B8);

  /// Sidebar active text / icon
  static const Color sidebarTextActive = Color(0xFFFFFFFF);

  // ---------------------------------------------------------------------------
  // Text Neutral Scale
  // ---------------------------------------------------------------------------
  /// High-contrast primary headings & values (Slate 900)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color text = textPrimary;

  /// Standard body and descriptive text (Slate 700)
  static const Color textSecondary = Color(0xFF334155);

  /// Secondary metadata, timestamps, helper text (Slate 500)
  static const Color textMuted = Color(0xFF64748B);

  /// Disabled / placeholder text (Slate 400)
  static const Color textDisabled = Color(0xFF94A3B8);

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [blueHorizon, Color(0xFF2E6FD9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient muniraGradient = LinearGradient(
    colors: [muniraViolet, Color(0xFFB558BD)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient purpleGradient = muniraGradient;

  static const LinearGradient tealGradient = LinearGradient(
    colors: [tealIlluminate, Color(0xFF22D3EE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
