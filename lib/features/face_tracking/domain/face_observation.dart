import 'dart:ui' show Offset, Rect;

import 'package:equatable/equatable.dart';

/// Parts of the face that [FaceTopology.features] can trace.
///
/// Left and right are the **person's** left and right (their left eye appears
/// on the right of an un-mirrored camera image), as in ML Kit and MediaPipe.
enum FaceFeature {
  faceOval,
  leftEyebrow,
  rightEyebrow,
  leftEye,
  rightEye,
  leftIris,
  rightIris,
  nose,
  lips,
  cheeks,
}

/// Single named points on the face. Engines fill the ones they know.
enum FaceKeyPoint {
  leftEye,
  rightEye,
  leftEar,
  rightEar,
  leftCheek,
  rightCheek,
  noseBase,
  noseTip,
  mouthLeft,
  mouthRight,
  mouthBottom,
}

/// Which of a face's [FaceObservation.points] belong together: the lines
/// that trace each feature, the full mesh, and the named key points.
///
/// A topology is fixed for an engine (MediaPipe always has the same 478
/// points), so engines share one instance across frames. Equality is by
/// identity, which keeps comparing frames cheap.
class FaceTopology {
  const FaceTopology({
    required this.pointCount,
    this.features = const {},
    this.mesh = const [],
    this.keyPoints = const {},
  });

  /// How many points a face with this topology has.
  final int pointCount;

  /// Lines (pairs of point indices) tracing each feature.
  final Map<FaceFeature, List<(int, int)>> features;

  /// Lines of the full surface mesh, if the engine has one.
  final List<(int, int)> mesh;

  /// Index of each named point the engine knows.
  final Map<FaceKeyPoint, int> keyPoints;
}

/// Which way the head points, in degrees. 0/0/0 is looking straight at the
/// camera. Sign conventions follow the engine and may differ between them.
class HeadPose extends Equatable {
  const HeadPose({required this.yaw, required this.pitch, required this.roll});

  /// Turning left/right.
  final double yaw;

  /// Nodding up/down.
  final double pitch;

  /// Tilting toward a shoulder.
  final double roll;

  @override
  List<Object?> get props => [yaw, pitch, roll];
}

/// One face in one camera frame, as measured by whichever face engine is in
/// use.
///
/// This is the app's own type: screens, the emotion reader and anything
/// ported to other repos depend on this, never on an engine's classes. Each
/// engine adapter in `face_tracking/data/` converts into it.
///
/// Positions are in camera image pixels; use `ImageToViewMapper` to put them
/// on screen.
class FaceObservation extends Equatable {
  const FaceObservation({
    required this.boundingBox,
    this.points = const [],
    this.topology = emptyTopology,
    this.expressions = const {},
    this.headPose,
  });

  static const FaceTopology emptyTopology = FaceTopology(pointCount: 0);

  final Rect boundingBox;

  /// Every tracked point (478 for MediaPipe). [topology] says what they are.
  final List<Offset> points;

  final FaceTopology topology;

  /// Raw expression measurements from 0 to 1, keyed by the engine's names
  /// (MediaPipe's 52 blendshapes such as `browInnerUp` and `mouthSmileLeft`,
  /// or ML Kit's `smile`). They describe movement only, not emotions.
  final Map<String, double> expressions;

  final HeadPose? headPose;

  /// The position of a named point, or `null` if the engine doesn't have it.
  Offset? keyPoint(FaceKeyPoint keyPoint) {
    final index = topology.keyPoints[keyPoint];
    return index == null || index >= points.length ? null : points[index];
  }

  FaceObservation copyWith({
    Rect? boundingBox,
    List<Offset>? points,
    Map<String, double>? expressions,
    HeadPose? headPose,
  }) {
    return FaceObservation(
      boundingBox: boundingBox ?? this.boundingBox,
      points: points ?? this.points,
      topology: topology,
      expressions: expressions ?? this.expressions,
      headPose: headPose ?? this.headPose,
    );
  }

  /// The box around [points].
  static Rect boundsOf(Iterable<Offset> points) {
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final p in points) {
      if (p.dx < left) left = p.dx;
      if (p.dx > right) right = p.dx;
      if (p.dy < top) top = p.dy;
      if (p.dy > bottom) bottom = p.dy;
    }
    return left.isFinite ? Rect.fromLTRB(left, top, right, bottom) : Rect.zero;
  }

  @override
  List<Object?> get props => [
    boundingBox,
    points,
    topology,
    expressions,
    headPose,
  ];
}
