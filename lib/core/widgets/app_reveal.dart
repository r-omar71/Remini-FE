import 'package:material_ui/material_ui.dart';

/// Tells the first screen when it may play its entrance.
///
/// The launch animation (`SplashGate`) covers the app while it starts, so an
/// entrance played underneath it would be over before anyone saw it. The
/// splash provides this with `false`, and sets it to `true` as its logo
/// leaves the screen. With no splash above (tests, later screens), entrances
/// play straight away.
class AppReveal extends InheritedNotifier<ValueNotifier<bool>> {
  const AppReveal({
    required ValueNotifier<bool> revealed,
    required super.child,
    super.key,
  }) : super(notifier: revealed);

  /// Whether entrances may play now. Widgets that call this rebuild (and get
  /// `didChangeDependencies`) when it turns true.
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppReveal>()
          ?.notifier
          ?.value ??
      true;
}
