import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// VLON Brand Colors — the ONE place these are defined.
// Every screen imports this file instead of redefining VlonColors locally.
// If the brand palette ever changes, update it here only.
// ---------------------------------------------------------------------------
class VlonColors {
  static const Color gradientTop = Color(0xFF4A148C);
  static const Color gradientBottom = Color(0xFF1E3A8A);
  static const Color background = Color(0xFFF8FAFC);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color chipBg = Color(0xFFEFEDF7);
  static const Color textDark = Color(0xFF0F172A);      // headings
  static const Color textGray = Color(0xFF6B7280);      // secondary/muted text
  static const Color textLabel = Color(0xFF374151);     // form field labels
  static const Color inputBorder = Color(0xFFE5E7EB);   // input outline
  static const Color inputHint = Color(0xFFADB5BD);     // placeholder text
  static const Color accentPurple = Color(0xFF4A148C);
  static const Color border = Color(0xFFECECF2);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientTop, gradientBottom],
  );

  // Vertical variant — matches the original splash screen's top-to-bottom
  // gradient direction. Use this one for splash/onboarding-style full-bleed
  // backgrounds; use primaryGradient for buttons/cards/banners.
  static const LinearGradient verticalGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [gradientTop, gradientBottom],
  );
}