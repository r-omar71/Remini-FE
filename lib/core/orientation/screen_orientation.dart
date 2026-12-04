import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Which way the screen may turn.
///
/// The whole app turns freely (portrait and landscape, tablets and phones),
/// except the run-session screen, which is always landscape. Wrap that
/// screen in [LandscapeOnly].
abstract final class ScreenOrientation {
  static Future<void> allowAll() =>
      SystemChrome.setPreferredOrientations(const []);

  static Future<void> landscapeOnly() => SystemChrome.setPreferredOrientations(
    const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
  );
}

/// Locks the screen to landscape while [child] is shown, and lets it turn
/// freely again when the screen is closed.
///
/// Used by the run-session screen:
///
/// ```dart
/// GoRoute(
///   path: RunSessionPage.routePath,
///   builder: (context, state) => const LandscapeOnly(child: RunSessionPage()),
/// )
/// ```
class LandscapeOnly extends StatefulWidget {
  const LandscapeOnly({required this.child, super.key});

  final Widget child;

  @override
  State<LandscapeOnly> createState() => _LandscapeOnlyState();
}

class _LandscapeOnlyState extends State<LandscapeOnly> {
  @override
  void initState() {
    super.initState();
    ScreenOrientation.landscapeOnly().ignore();
  }

  @override
  void dispose() {
    ScreenOrientation.allowAll().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
