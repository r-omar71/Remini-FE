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
}
