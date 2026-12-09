import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/theme/app_theme.dart';
import 'package:remini/features/splash/widgets/splash_logo_painter.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Plays the launch animation over [child], then fades away.
///
/// The app starts underneath, so the first screen is ready when the splash
/// leaves. The background matches the native launch screen
/// (`flutter_native_splash` in pubspec.yaml), so the handover is invisible.
/// When the device asks for reduced motion, the finished logo shows briefly
/// instead.
class SplashGate extends StatefulWidget {
  const SplashGate({
    required this.child,
    this.loadArt = SplashArt.load,
    super.key,
  });

  final Widget child;

  /// Loads the shader and logo field. Tests pass their own.
  final Future<SplashArt> Function() loadArt;

  static const Color background = AppColors.lilac;
  static const Color foreground = AppColors.primary;

  /// Seconds into the animation at which each part finishes.
  static const double wordmarkStart = 2.9;
  static const double wordmarkDone = 3.6;
  static const double end = 4;

  static const Duration fadeOut = Duration(milliseconds: 450);
  static const Duration reducedMotionHold = Duration(milliseconds: 700);

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with TickerProviderStateMixin {
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (SplashGate.end * 1000).round()),
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: SplashGate.fadeOut,
    value: 1,
  );
  final ValueNotifier<double> _seconds = ValueNotifier(0);

  SplashArt? _art;
  ui.FragmentShader? _shader;
  bool _started = false;
  bool _gone = false;
  Timer? _hold;

  @override
  void initState() {
    super.initState();
    _timeline
      ..addListener(() => _seconds.value = _timeline.value * SplashGate.end)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _leave();
      });
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final art = await widget.loadArt();
      if (!mounted) {
        art.dispose();
        return;
      }
      setState(() {
        _art = art;
        _shader = art.program.fragmentShader();
      });
      _startIfReady();
    } on Object catch (error, stack) {
      // No animation is better than no app: show the first screen.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'splash',
          context: ErrorDescription('loading the launch animation'),
        ),
      );
      if (mounted) _leave();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startIfReady();
  }

  void _startIfReady() {
    if (_started || _art == null || !mounted) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _timeline.value = 1;
      _hold = Timer(SplashGate.reducedMotionHold, _leave);
    } else {
      unawaited(_timeline.forward());
    }
  }

  void _leave() {
    if (!mounted || _exit.isAnimating || _gone) return;
    unawaited(
      _exit.reverse().then((_) {
        if (mounted) setState(() => _gone = true);
      }),
    );
  }

  @override
  void dispose() {
    _hold?.cancel();
    _timeline.dispose();
    _exit.dispose();
    _seconds.dispose();
    _shader?.dispose();
    _art?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        FadeTransition(
          opacity: _exit,
          child: AbsorbPointer(
            child: ColoredBox(
              color: SplashGate.background,
              child: _shader == null ? null : _buildArt(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArt(BuildContext context) {
    final title = AppLocalizations.of(context).appTitle;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        // Logo width; the preview used 170 on a 390-wide phone.
        final unit = math.min(size.shortestSide * 0.44, 240.0);
        final halfHeight = 0.513 * unit; // top of the top lobe to bottom dot
        final gap = unit * 33 / 170;
        final fontSize = unit * 40 / 170;
        final textHeight = fontSize * 1.2;
        // Centre the logo and the name together.
        final center = Offset(
          size.width / 2,
          size.height / 2 - (gap + textHeight) / 2,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              label: title,
              image: true,
              child: CustomPaint(
                painter: SplashLogoPainter(
                  shader: _shader!,
                  logoField: _art!.logoField,
                  seconds: _seconds,
                  logoCenter: center,
                  logoWidth: unit,
                  devicePixelRatio: dpr,
                  background: SplashGate.background,
                  foreground: SplashGate.foreground,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: center.dy + halfHeight + gap,
              child: ExcludeSemantics(
                child: ValueListenableBuilder<double>(
                  valueListenable: _seconds,
                  builder: (context, t, child) {
                    final w = Curves.easeOutCubic.transform(
                      ((t - SplashGate.wordmarkStart) /
                              (SplashGate.wordmarkDone -
                                  SplashGate.wordmarkStart))
                          .clamp(0.0, 1.0),
                    );
                    return Opacity(
                      opacity: w,
                      child: Transform.translate(
                        offset: Offset(0, (1 - w) * fontSize * 0.3),
                        child: child,
                      ),
                    );
                  },
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: fontSize,
                      height: 1.2,
                      letterSpacing: 0.5,
                      color: SplashGate.foreground,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
