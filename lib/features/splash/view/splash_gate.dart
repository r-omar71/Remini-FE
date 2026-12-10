import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/theme/app_theme.dart';
import 'package:remini/core/widgets/app_reveal.dart';
import 'package:remini/features/splash/widgets/splash_logo_painter.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Plays the launch animation over [child], then hands over to it.
///
/// The app starts underneath, so the first screen is ready when the splash
/// leaves. The background matches the native launch screen
/// (`flutter_native_splash` in pubspec.yaml), so the handover is invisible.
///
/// At the end the logo rolls off towards the start side of the screen (left
/// in English, right in Arabic), where the dashboard's own logo then rolls
/// in. The background, the same colour as the page under it, goes away at
/// once, and as the logo leaves, [AppReveal] lets the first screen play its
/// entrance. When the device asks for reduced motion, or the animation can't
/// load, the splash fades instead.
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

  /// How long the logo takes to roll off the screen.
  static const Duration rollOut = Duration(milliseconds: 850);

  /// How far through [rollOut] the first screen starts its entrance: the
  /// logo is mostly gone by then.
  static const double revealAt = 0.6;

  /// The logo artwork (light on transparent), tinted [foreground]. The
  /// shader's last frame is this same shape, so the swap doesn't show.
  static const AssetImage logoImage = AssetImage('assets/splash/logo_mark.png');

  /// Height of [logoImage] over its width.
  static const double logoAspect = 487 / 473;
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
  late final AnimationController _roll = AnimationController(
    vsync: this,
    duration: SplashGate.rollOut,
  );
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  final ValueNotifier<bool> _revealed = ValueNotifier(false);

  SplashArt? _art;
  ui.FragmentShader? _shader;
  bool _started = false;
  bool _gone = false;
  bool _rolling = false;
  bool _precached = false;
  Timer? _hold;

  @override
  void initState() {
    super.initState();
    _timeline
      ..addListener(() => _seconds.value = _timeline.value * SplashGate.end)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _leave();
      });
    _roll.addListener(() {
      if (_roll.value >= SplashGate.revealAt) _revealed.value = true;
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
    if (!_precached) {
      _precached = true;
      // Ready before the swap from the shader, so no frame is blank.
      unawaited(precacheImage(SplashGate.logoImage, context));
    }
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
    if (!mounted || _exit.isAnimating || _rolling || _gone) return;
    if (_art != null && !MediaQuery.disableAnimationsOf(context)) {
      setState(() => _rolling = true);
      unawaited(
        _roll.forward().then((_) {
          if (mounted) setState(() => _gone = true);
        }),
      );
      return;
    }
    _revealed.value = true;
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
    _roll.dispose();
    _seconds.dispose();
    _revealed.dispose();
    _shader?.dispose();
    _art?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Always the same Stack, so the app underneath keeps its state (and
    // doesn't replay its entrance) when the splash goes.
    return Stack(
      fit: StackFit.expand,
      children: [
        AppReveal(revealed: _revealed, child: widget.child),
        if (_gone)
          const SizedBox.shrink()
        else if (_rolling)
          IgnorePointer(child: _buildRollOut(context))
        else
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

  /// The finished logo and name, laid out like the animation's last frame,
  /// as the logo rolls off and the name fades.
  Widget _buildRollOut(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, box) {
        final g = _SplashLayout(box.biggest);
        final logoHeight = g.unit * SplashGate.logoAspect;
        // Far enough that the whole logo leaves the screen.
        final distance =
            (rtl ? g.size.width - g.center.dx : g.center.dx) + g.unit * 0.6;
        final logo = Image(
          image: SplashGate.logoImage,
          width: g.unit,
          height: logoHeight,
          fit: BoxFit.fill,
          color: SplashGate.foreground,
          colorBlendMode: BlendMode.srcIn,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        );
        return AnimatedBuilder(
          animation: _roll,
          builder: (context, _) {
            final t = Curves.easeInCubic.transform(_roll.value);
            final dx = (rtl ? 1 : -1) * distance * t;
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: g.center.dx - g.unit / 2,
                  top: g.center.dy - logoHeight / 2,
                  child: Transform.translate(
                    offset: Offset(dx, 0),
                    // Rolls like a wheel: turned by the distance travelled
                    // over its radius, anticlockwise going left.
                    child: Transform.rotate(
                      angle: dx / (g.unit / 2),
                      child: logo,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: g.textTop,
                  child: Opacity(
                    opacity: 1 - (_roll.value / 0.3).clamp(0.0, 1.0),
                    child: _wordmark(context, g.fontSize),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _wordmark(BuildContext context, double fontSize) => Text(
    AppLocalizations.of(context).appTitle,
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
  );

  Widget _buildArt(BuildContext context) {
    final title = AppLocalizations.of(context).appTitle;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final g = _SplashLayout(box.biggest);
        final unit = g.unit;
        final center = g.center;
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
              top: g.textTop,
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
                        offset: Offset(0, (1 - w) * g.fontSize * 0.3),
                        child: child,
                      ),
                    );
                  },
                  child: _wordmark(context, g.fontSize),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Where the logo and the name sit on a screen of [size], shared by the
/// animation and the roll-off so they line up exactly.
class _SplashLayout {
  _SplashLayout(this.size) {
    // Logo width; the preview used 170 on a 390-wide phone.
    unit = math.min(size.shortestSide * 0.44, 240.0);
    final halfHeight = 0.513 * unit; // top of the top lobe to bottom dot
    final gap = unit * 33 / 170;
    fontSize = unit * 40 / 170;
    final textHeight = fontSize * 1.2;
    // Centre the logo and the name together.
    center = Offset(size.width / 2, size.height / 2 - (gap + textHeight) / 2);
    textTop = center.dy + halfHeight + gap;
  }

  final Size size;
  late final double unit;
  late final double fontSize;
  late final Offset center;
  late final double textTop;
}
