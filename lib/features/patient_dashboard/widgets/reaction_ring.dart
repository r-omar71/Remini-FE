import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

/// Ring showing the share of positive reactions, with the percentage inside.
/// The violet arc sweeps in when it first appears.
class ReactionRing extends StatelessWidget {
  const ReactionRing({required this.percent, this.size = 46, super.key});

  final int percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : percent / 100, end: percent / 100),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(value, Directionality.of(context)),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Text(
            '$percent%',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: size * 0.24,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.direction);

  final double fraction;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      paint..color = AppColors.neutral,
    );
    if (fraction <= 0) return;
    // Clockwise in English, anticlockwise in Arabic.
    final sweep = math.pi * 2 * fraction.clamp(0, 1);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      direction == TextDirection.rtl ? -sweep : sweep,
      false,
      paint..color = AppColors.positive,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.direction != direction;
}
