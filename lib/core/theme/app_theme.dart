import 'package:material_ui/material_ui.dart';

/// App-wide look. The users are older adults and caregivers, so touch
/// targets are large (NFR-1). Colours and type will follow the UX design.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF3D6F8E);

  /// Minimum height for buttons (WCAG 2.2 target size, comfortable for
  /// older users).
  static const double minTouchTarget = 56;

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    const buttonSize = Size(88, minTouchTarget);

    return ThemeData(
      colorScheme: colorScheme,
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: buttonSize),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: buttonSize),
      ),
      listTileTheme: const ListTileThemeData(minVerticalPadding: 12),
    );
  }
}
