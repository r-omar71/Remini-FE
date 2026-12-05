import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/face_tracking/domain/face_observation.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

FaceObservation fakeFace({
  Rect box = const Rect.fromLTWH(100, 100, 200, 200),
  List<Offset> points = const [],
  FaceTopology topology = FaceObservation.emptyTopology,
  Map<String, double> expressions = const {},
  HeadPose? headPose,
}) {
  return FaceObservation(
    boundingBox: box,
    points: points,
    topology: topology,
    expressions: expressions,
    headPose: headPose,
  );
}

FaceTrackingFrame fakeFrame({
  List<FaceObservation>? faces,
  DateTime? capturedAt,
}) {
  return FaceTrackingFrame(
    faces: faces ?? [fakeFace()],
    imageSize: const Size(640, 480),
    rotation: FrameRotation.deg0,
    lensDirection: CameraLensDirection.front,
    processingTime: const Duration(milliseconds: 12),
    capturedAt: capturedAt ?? DateTime(2026, 11, 27, 10),
  );
}
