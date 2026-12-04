import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

/// App-wide look. The users are older adults and caregivers, so touch
/// targets are large (NFR-1). Colours come from [AppColors].
abstract final class AppTheme {
  /// Minimum height for buttons (WCAG 2.2 target size, comfortable for
  /// older users).
  static const double minTouchTarget = 56;

  /// Corner radius of the big dashboard cards.
  static const double cardRadius = 26;

  /// Set this once the Inter (English) and Thmanyah Sans (Arabic) font files
  /// are added under `assets/fonts/` and listed in pubspec.yaml. Until then
  /// the platform font is used (Roboto on Android, SF on iOS).
  static const String? fontFamily = null;

  static ThemeData light() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          secondary: AppColors.lavender,
          tertiary: AppColors.peach,
          error: AppColors.alert,
          surface: AppColors.card,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.mutedText,
          outlineVariant: AppColors.divider,
        );
    const buttonSize = Size(88, minTouchTarget);
    final base = ThemeData(
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      visualDensity: VisualDensity.standard,
    );
    final text = base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.pageBackground,
      textTheme: text.copyWith(
        // Patient name on the dashboard.
        headlineLarge: text.headlineLarge?.copyWith(
          fontSize: 38,
          fontWeight: FontWeight.w600,
          letterSpacing: -1,
          height: 1.15,
        ),
        // Big card titles ("Ready for a session?").
        headlineSmall: text.headlineSmall?.copyWith(
          fontSize: 25,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          height: 1.15,
        ),
        // Card and section titles.
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        // Row titles.
        titleSmall: text.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14),
        bodySmall: text.bodySmall?.copyWith(
          fontSize: 12.5,
          color: AppColors.mutedText,
        ),
        labelSmall: text.labelSmall?.copyWith(
          fontSize: 11,
          color: AppColors.faintText,
          letterSpacing: 0,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
      ),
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
