import 'package:material_ui/material_ui.dart';

/// The agreed Remi palette, plus the soft tints the hi-fi designs use.
///
/// Flat and calm on purpose: no heavy shadows, at most one subtle gradient
/// (the start card).
abstract final class AppColors {
  // Agreed palette.
  static const Color primary = Color(0xFF5B3E96); // violet
  static const Color lavender = Color(0xFF9C87D1);
  static const Color lilac = Color(0xFFEEE8F8);
  static const Color cream = Color(0xFFFBF9F6); // light background / on-dark
  static const Color ink = Color(0xFF2A2235); // main text
  static const Color peach = Color(0xFFF2A97E); // accent, later "negative"
  static const Color alert = Color(0xFFD9534F); // errors, End session

  // Surfaces used by the hi-fi dashboard.
  static const Color pageBackground = Color(0xFFEFE8F8);
  static const Color card = Color(0xFFF7F3FC);
  static const Color divider = Color(0xFFE9E1F3);
  static const Color gridLine = Color(0xFFDDD5E8);
  static const Color mutedText = Color(0xFF7A7287);
  static const Color faintText = Color(0xFFB3ABBE);
  static const Color startCardDeep = Color(0xFF2B1D47);
  static const Color onStartCardMuted = Color(0xFFCFC6DD);

  // Reaction colours. Sprint 1 has positive and neutral only; neutral is a
  // soft grey and peach is kept for negative in later sprints.
  static const Color positive = primary;
  static const Color positiveBackground = lilac;
  static const Color neutral = Color(0xFFBDB6C8);
  static const Color neutralBackground = Color(0xFFECE9F1);
  static const Color neutralText = Color(0xFF6E6879);
  static const Color negative = peach;
  static const Color negativeBackground = Color(0xFFFDF0E7);

  // Session screens (camera check, run session): dark, so the photo stands
  // out and the screen doesn't glare at the patient.
  static const Color sessionBackground = Color(0xFF211A2D);
  static const Color sessionControl = Color(0x8C2A2236);
  static const Color pausedCard = Color(0xFF5B3E96);
  static const Color pausedDial = Color(0xFF4E3483);
  static const Color pausedDialText = Color(0xFFCFC3EE);
  static const Color liveDot = Color(0xFFE0605A);
  static const Color endCardPetal1 = Color(0xFFE8907F);
  static const Color endCardPetal2 = Color(0xFFF2A97E);
  static const Color endCardPetal3 = Color(0xFFF7C6A8);
  static const Color endCardPetal4 = Color(0xFFFBE3D3);
}
