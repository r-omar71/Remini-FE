import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

/// The looping pictures on the paused, end and summary cards, built from
/// the Figma components "Anim / Paused knob", "Anim / End petal (smooth)"
/// and "Anim / Summary rings" (same sizes, colours, timing and easing).
///
/// When the system asks for less motion they stand still.

/// Runs [builder] with a value from 0 to 1 that loops forever: back and
/// forth ([reverse]) like Figma's A ⇄ B smart animate, or round and round.
class LoopingAnimation extends StatefulWidget {
  const LoopingAnimation({
    required this.duration,
    required this.builder,
    this.reverse = true,
    this.curve = Curves.easeInOut,
    super.key,
  });

  /// One way (A to B) when [reverse], one full turn otherwise.
  final Duration duration;
  final bool reverse;
  final Curve curve;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<LoopingAnimation> createState() => _LoopingAnimationState();
}

class _LoopingAnimationState extends State<LoopingAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: widget.reverse);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) =>
        widget.builder(context, widget.curve.transform(_controller.value)),
  );
}

/// Paused card: a dial with minute dots, the session progress ring and a
/// knob whose glow breathes (30 → 48 px, fading to 35 %, 1.2 s each way).
class PausedRingTimer extends StatelessWidget {
  const PausedRingTimer({
    required this.progress,
    required this.time,
    required this.of,
    super.key,
  });

  /// 0 to 1: how much of the session has passed.
  final double progress;
  final String time;
  final String of;

  static const size = 216.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          const Positioned.fill(child: CustomPaint(painter: _DialPainter())),
          Positioned.fill(
            child: LoopingAnimation(
              duration: const Duration(milliseconds: 1200),
              builder: (context, t) => CustomPaint(
                painter: _ProgressKnobPainter(progress: progress, glow: t),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                time,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 35,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
              Text(
                of,
                style: const TextStyle(
                  color: AppColors.pausedDialText,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / PausedRingTimer.size;
    final center = size.center(Offset.zero);
    canvas
      ..drawCircle(center, 73.44 * s, Paint()..color = AppColors.pausedDial)
      ..drawCircle(
        center,
        108 * s,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.94 * s
          ..color = Colors.white.withValues(alpha: 0.2),
      );
    // 60 minute dots, a bigger one every 5.
    for (var i = 0; i < 60; i++) {
      final big = i % 5 == 0;
      canvas.drawCircle(
        center + Offset.fromDirection(2 * pi * i / 60, 64.8 * s),
        (big ? 1.6 : 1) * s,
        Paint()..color = Colors.white.withValues(alpha: big ? 0.45 : 0.18),
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => false;
}

class _ProgressKnobPainter extends CustomPainter {
  const _ProgressKnobPainter({required this.progress, required this.glow});

  final double progress;

  /// 0 = state A, 1 = state B of the Figma knob.
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / PausedRingTimer.size;
    final center = size.center(Offset.zero);
    final radius = 108 * s;
    final sweep = 2 * pi * progress.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.94 * s
          ..strokeCap = StrokeCap.round
          ..color = Colors.white,
      );
    }
    final knob = center + Offset.fromDirection(-pi / 2 + sweep, radius);
    canvas
      ..drawCircle(
        knob,
        (15 + 9 * glow) * s,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22 * (1 - 0.65 * glow)),
      )
      ..drawCircle(knob, 8 * s, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ProgressKnobPainter old) =>
      old.progress != progress || old.glow != glow;
}

/// End card: four layered peach petals with a red centre, turning slowly
/// clockwise (Figma: 7.5° per 1.09 s step, linear).
///
/// The petals are drawn once and cached; each frame only turns that cached
/// picture, so the animation costs almost nothing, even over the blur.
class EndPetal extends StatefulWidget {
  const EndPetal({super.key});

  static const size = 220.0;

  @override
  State<EndPetal> createState() => _EndPetalState();
}

class _EndPetalState extends State<EndPetal>
    with SingleTickerProviderStateMixin {
  // A full turn; the shape repeats every quarter turn.
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 52360),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.stop();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: EndPetal.size,
      child: RotationTransition(
        turns: _turn,
        filterQuality: FilterQuality.medium,
        child: const RepaintBoundary(
          child: CustomPaint(painter: _PetalPainter()),
        ),
      ),
    );
  }
}

class _PetalPainter extends CustomPainter {
  const _PetalPainter();

  // (colour, size against the outer layer, own extra rotation in degrees),
  // from "Anim / End petal" frame 0. Every layer shares the same centre, so
  // the red dot stays in the middle while it turns.
  static const _layers = [
    (AppColors.endCardPetal1, 1.0, 0.0),
    (AppColors.endCardPetal2, 0.774, 3.4),
    (AppColors.endCardPetal3, 0.535, 6.9),
    (AppColors.endCardPetal4, 0.288, 10.3),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / EndPetal.size;
    final center = size.center(Offset.zero);
    for (final (color, scale, spin) in _layers) {
      // Soft four-lobed outline: radius swings ±10.9 % around 91 px.
      final r = 91.15 * s * scale;
      final rot = spin * pi / 180;
      final path = Path();
      for (var k = 0; k <= 160; k++) {
        final a = 2 * pi * k / 160;
        final rr = r * (1 + 0.109 * cos(4 * (a - 29 * pi / 180)));
        final p = center + Offset.fromDirection(a + rot, rr);
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), Paint()..color = color);
    }
    canvas.drawCircle(center, 7.7 * s, Paint()..color = AppColors.alert);
  }

  @override
  bool shouldRepaint(_PetalPainter old) => false;
}

/// Summary card: five flat rings around a light centre that breathe out and
/// in (outer ring 240 → 264 px, 1.8 s each way).
class SummaryRings extends StatelessWidget {
  const SummaryRings({super.key});

  static const size = 240.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: LoopingAnimation(
        duration: const Duration(milliseconds: 1800),
        builder: (context, t) => CustomPaint(painter: _RingsPainter(t: t)),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({required this.t});

  final double t;

  // (diameter in A, diameter in B, colour), outer ring first.
  static final _rings = [
    (240.0, 264.0, Colors.white.withValues(alpha: 0.08)),
    (192.0, 208.3, Colors.white.withValues(alpha: 0.12)),
    (144.0, 154.1, AppColors.lavender.withValues(alpha: 0.55)),
    (96.0, 101.3, const Color(0xFFB4A3DD).withValues(alpha: 0.8)),
    (48.0, 49.9, AppColors.lilac),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / SummaryRings.size;
    final center = size.center(Offset.zero);
    for (final (a, b, color) in _rings) {
      final d = a + (b - a) * t;
      canvas.drawCircle(center, d / 2 * s, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}
