import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'scout_theme.dart';

/// Plus Jakarta Sans type ramp with Lobster reserved for signature titles.
///
/// Sizes and line heights follow the RemoteScout warm-neutral design system.
TextTheme buildTextTheme(Brightness brightness) {
  final colors =
      brightness == Brightness.dark ? ScoutColors.dark : ScoutColors.light;

  TextStyle style(
    double size,
    FontWeight weight,
    double lineHeight, {
    Color? color,
    double? letterSpacing,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        height: lineHeight / size,
        color: color ?? colors.onSurface,
        letterSpacing: letterSpacing,
      );

  return TextTheme(
    displaySmall: style(32, FontWeight.w400, 38, letterSpacing: 0),
    headlineMedium: style(24, FontWeight.w700, 30, letterSpacing: -0.3),
    headlineSmall: style(22, FontWeight.w600, 28, letterSpacing: -0.2),
    titleLarge: style(18, FontWeight.w700, 24, letterSpacing: -0.1),
    titleMedium: style(16, FontWeight.w600, 22),
    titleSmall: style(14, FontWeight.w600, 20),
    bodyLarge: style(16, FontWeight.w400, 24),
    bodyMedium: style(14, FontWeight.w400, 20),
    bodySmall: style(12, FontWeight.w400, 16, color: colors.muted),
    labelLarge: style(14, FontWeight.w600, 20),
    labelMedium: style(12, FontWeight.w600, 16, letterSpacing: 0.2),
    labelSmall: style(12, FontWeight.w500, 14, color: colors.muted),
  );
}
