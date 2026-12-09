import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart' show TargetPlatform, ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/face_tracking/domain/face_observation.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/session/repository/face_framing.dart';

/// The latest face tracking frame and how the preview showing it is turned.
typedef FaceMeshFrame = ({FaceTrackingFrame frame, int previewQuarterTurns});

/// Draws the tracked face on the live camera preview, every frame: the
/// surface mesh, the outlines of the face, brows, eyes, irises, nose and
/// lips, and every one of MediaPipe's 478 points.
///
/// Points are placed with [FaceFraming.pointsInBox], the same mapping the
/// "face in the oval" check uses, so the mesh sits on the face in the
/// picture and agrees with the check. Repaints on its own when [frames]
/// changes, without rebuilding any widgets.
class FaceMeshPainter extends CustomPainter {
  FaceMeshPainter({required this.frames, required this.platform})
    : super(repaint: frames);

  final ValueListenable<FaceMeshFrame?> frames;
  final TargetPlatform platform;

  /// The camera check's preview height, where lines and dots are full size.
  static const _fullSize = 600.0;

  static final Paint _meshPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.5
    ..color = const Color(0x40FFFFFF);

  static final Paint _pointPaint = Paint()
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xB3FFFFFF);

  static const Map<FaceFeature, Color> _featureColors = {
    FaceFeature.faceOval: AppColors.lilac,
    FaceFeature.leftEyebrow: AppColors.peach,
    FaceFeature.rightEyebrow: AppColors.peach,
    FaceFeature.leftEye: AppColors.lavender,
    FaceFeature.rightEye: AppColors.lavender,
    FaceFeature.leftIris: AppColors.lilac,
    FaceFeature.rightIris: AppColors.lilac,
    FaceFeature.nose: AppColors.lilac,
    FaceFeature.lips: AppColors.peach,
    FaceFeature.cheeks: AppColors.lilac,
  };

  static final Map<FaceFeature, Paint> _featurePaints = {
    for (final MapEntry(:key, :value) in _featureColors.entries)
      key: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..color = value.withValues(alpha: 0.9),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final latest = frames.value;
    if (latest == null || size.isEmpty) return;
    final face = latest.frame.primaryFace;
    if (face == null || face.points.isEmpty) return;

    final points = FaceFraming.pointsInBox(
      face.points,
      frame: latest.frame,
      platform: platform,
      previewQuarterTurns: latest.previewQuarterTurns,
      box: size,
    );
    final topology = face.topology;
    // Thinner lines and smaller dots on a small preview (the session's
    // corner card), so the face stays readable instead of a white blob.
    final scale = (size.shortestSide / _fullSize).clamp(0.4, 1.0);

    if (topology.mesh.isNotEmpty) {
      _meshPaint.strokeWidth = 0.5 * scale;
      canvas.drawPath(_edges(topology.mesh, points), _meshPaint);
    }
    for (final MapEntry(:key, :value) in topology.features.entries) {
      final paint = _featurePaints[key];
      if (paint == null) continue;
      paint.strokeWidth = 1.4 * scale;
      canvas.drawPath(_edges(value, points), paint);
    }
    _pointPaint.strokeWidth = 1.8 * scale;
    canvas.drawPoints(PointMode.points, points, _pointPaint);
  }

  /// One path for many lines, so they're drawn in a single call.
  static Path _edges(List<(int, int)> edges, List<Offset> points) {
    final path = Path();
    for (final (a, b) in edges) {
      if (a >= points.length || b >= points.length) continue;
      path
        ..moveTo(points[a].dx, points[a].dy)
        ..lineTo(points[b].dx, points[b].dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(FaceMeshPainter old) =>
      old.frames != frames || old.platform != platform;
}
