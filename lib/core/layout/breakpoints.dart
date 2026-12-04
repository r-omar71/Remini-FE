import 'package:material_ui/material_ui.dart';

/// The three layouts the app is designed for.
///
/// * [phone]: narrower than 600 (phones in portrait).
/// * [tabletPortrait]: 600 to 1023 (tablets in portrait, phones in landscape).
/// * [tabletLandscape]: 1024 and wider (the Medium Tablet emulator at
///   1280×800, iPads in landscape).
enum ScreenSize {
  phone,
  tabletPortrait,
  tabletLandscape;

  static const double tabletMinWidth = 600;
  static const double landscapeMinWidth = 1024;

  static ScreenSize fromWidth(double width) {
    if (width >= landscapeMinWidth) return ScreenSize.tabletLandscape;
    if (width >= tabletMinWidth) return ScreenSize.tabletPortrait;
    return ScreenSize.phone;
  }

  static ScreenSize of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);

  bool get isPhone => this == ScreenSize.phone;

  /// Space between the screen edge and the content.
  double get pagePadding => switch (this) {
    ScreenSize.phone => 20,
    ScreenSize.tabletPortrait => 36,
    ScreenSize.tabletLandscape => 44,
  };

  /// Space between cards.
  double get gap => isPhone ? 16 : 20;
}
