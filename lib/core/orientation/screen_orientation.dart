import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Which way the screen may turn.
///
/// The whole app turns freely (portrait and landscape, tablets and phones),
/// except the camera check and run-session screens, which are always
/// landscape. Wrap those screens in [LandscapeOnly].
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
  /// How many landscape-only screens are open. Going from one to the next
  /// (camera check -> session) briefly has both, so the lock is only lifted
  /// once the last one closes.
  static var _open = 0;

  @override
  void initState() {
    super.initState();
    _open++;
    // Turns the screen to landscape right away, even if the tablet is held
    // in portrait when the screen opens.
    ScreenOrientation.landscapeOnly().ignore();
  }

  @override
  void dispose() {
    _open--;
    if (_open == 0) ScreenOrientation.allowAll().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
