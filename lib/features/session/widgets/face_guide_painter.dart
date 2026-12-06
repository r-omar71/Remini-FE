import 'dart:math';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';

/// Where the face should sit in the camera picture. Shared by the painter
/// and by the camera service's "face in position" check, so what the
/// caregiver sees and what the check decides always agree.
abstract final class FaceGuide {
  /// The oval inside a camera picture of [size] (Figma 1c/1d: a 300 x 380
  /// oval in an 800 x 600 picture).
  ///
  /// For the check, pass the preview box size in the same units as the face
  /// points once they're mapped from camera pixels onto the preview (for
  /// example, `FaceGuide.ovalIn(const Size(4, 3))` with points scaled to a
  /// 4 x 3 box).
  static Rect ovalIn(Size size) {
    final ovalHeight = size.height * 0.633;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.45),
      width: ovalHeight * 0.79,
      height: ovalHeight,
    );
  }
}

/// The oval the face should sit in: solid lavender when the face is in
/// place, dashed peach otherwise. The real face mesh is drawn by the camera
/// service's preview underneath.
class FaceGuidePainter extends CustomPainter {
  const FaceGuidePainter({required this.inPosition, this.strokeWidth = 3});

  final bool inPosition;
  final double strokeWidth;

  /// The oval's colour for [inPosition].
  static Color colorFor({required bool inPosition}) => inPosition
      ? AppColors.lavender.withValues(alpha: 0.9)
      : AppColors.peach.withValues(alpha: 0.85);

  @override
  void paint(Canvas canvas, Size size) {
    final oval = FaceGuide.ovalIn(size);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = colorFor(inPosition: inPosition);

    if (inPosition) {
      canvas.drawOval(oval, stroke);
    } else {
      _dashedOval(canvas, oval, stroke);
    }
  }

  void _dashedOval(Canvas canvas, Rect oval, Paint paint) {
    // 10 on, 10 off, as in Figma.
    final path = Path()..addOval(oval);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 20) {
        canvas.drawPath(metric.extractPath(d, d + 10), paint);
      }
    }
  }

  @override
  bool shouldRepaint(FaceGuidePainter old) =>
      old.inPosition != inPosition || old.strokeWidth != strokeWidth;
}

/// A drawn stand-in face in the oval, for the pretend camera (and the small
/// session card until it shows the live picture). The real camera draws the
/// tracked face instead (`FaceMeshPainter`).
class StandInFacePainter extends CustomPainter {
  const StandInFacePainter({
    required this.tint,
    this.dotRadius = 2.6,
    this.faceShift = Offset.zero,
  });

  final Color tint;
  final double dotRadius;

  /// Where the face sits compared with the oval, as a fraction of the oval
  /// size: zero when centred. The fake camera moves it into place.
  final Offset faceShift;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = FaceGuide.ovalIn(size);
    _landmarks(
      canvas,
      oval.shift(Offset(faceShift.dx * oval.width, faceShift.dy * oval.height)),
      tint,
    );
  }

  /// A simple face mesh: jaw line, brows, eyes, nose and mouth.
  void _landmarks(Canvas canvas, Rect oval, Color tint) {
    Offset at(double x, double y) =>
        Offset(oval.left + oval.width * x, oval.top + oval.height * y);

    final jaw = [
      for (var i = 0; i <= 16; i++)
        () {
          final a = pi * (i / 16);
          return at(0.5 - 0.47 * cos(a), 0.42 + 0.5 * sin(a));
        }(),
    ];
    List<Offset> ellipse(double cx, double cy, double rx, double ry, int n) => [
      for (var i = 0; i < n; i++)
        at(cx + rx * cos(2 * pi * i / n), cy + ry * sin(2 * pi * i / n)),
    ];
    final leftBrow = [
      for (var i = 0; i < 5; i++)
        at(0.18 + i * 0.06, 0.37 - (i == 2 ? 0.02 : 0)),
    ];
    final rightBrow = [
      for (var i = 0; i < 5; i++)
        at(0.58 + i * 0.06, 0.37 - (i == 2 ? 0.02 : 0)),
    ];
    final leftEye = ellipse(0.33, 0.45, 0.08, 0.025, 6);
    final rightEye = ellipse(0.67, 0.45, 0.08, 0.025, 6);
    final nose = [for (var i = 0; i < 4; i++) at(0.5, 0.45 + i * 0.05)];
    final nostrils = [
      at(0.42, 0.65),
      at(0.46, 0.665),
      at(0.54, 0.665),
      at(0.58, 0.65),
    ];
    final mouth = ellipse(0.5, 0.79, 0.15, 0.03, 10);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = tint.withValues(alpha: 0.6);
    for (final group in [jaw, leftBrow, rightBrow, nose]) {
      canvas.drawPoints(PointMode.polygon, group, line);
    }
    for (final loop in [leftEye, rightEye, mouth]) {
      canvas.drawPoints(PointMode.polygon, [...loop, loop.first], line);
    }

    final dot = Paint()..color = Colors.white;
    for (final p in [
      ...jaw,
      ...leftBrow,
      ...rightBrow,
      ...leftEye,
      ...rightEye,
      ...nose,
      ...nostrils,
      ...mouth,
    ]) {
      canvas.drawCircle(p, dotRadius, dot);
    }
  }

  @override
  bool shouldRepaint(StandInFacePainter old) =>
      old.tint != tint ||
      old.dotRadius != dotRadius ||
      old.faceShift != faceShift;
}
