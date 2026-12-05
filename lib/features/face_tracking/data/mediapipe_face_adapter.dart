import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:remini/features/face_tracking/domain/face_observation.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

/// Converts MediaPipe Face Landmarker results into the app's own
/// [FaceObservation]s. The only place that knows MediaPipe's result classes.
///
/// ## Coordinates
///
/// MediaPipe gives each point normalized (0 to 1) to the image **as it was
/// passed in**, before the rotation it applied. That is the same space ML Kit
/// uses on iOS, so on iOS points are simply scaled to pixels. ML Kit on
/// Android instead reports positions in the upright (rotated) image, and
/// `ImageToViewMapper` expects that there, so on Android points are rotated
/// into that space. Both engines then draw through the same mapper.
abstract final class MediaPipeFaceAdapter {
  /// Number of points in Google's face landmarker bundle (468 + 10 iris).
  static const int pointCount = 478;

  /// The topology every MediaPipe face shares.
  static final FaceTopology topology = _buildTopology();

  static List<FaceObservation> toObservations(
    FaceLandmarkerResult result, {
    required Size imageSize,
    required FrameRotation rotation,
    required TargetPlatform platform,
  }) {
    return [
      for (var i = 0; i < result.faceLandmarks.length; i++)
        if (result.faceLandmarks[i].length == pointCount)
          _toObservation(
            result.faceLandmarks[i],
            blendshapes: i < result.faceBlendshapes.length
                ? result.faceBlendshapes[i]
                : const [],
            matrix: i < result.facialTransformationMatrixes.length
                ? result.facialTransformationMatrixes[i]
                : null,
            imageSize: imageSize,
            rotation: rotation,
            platform: platform,
          ),
    ];
  }

  static FaceObservation _toObservation(
    List<NormalizedLandmark> landmarks, {
    required List<MediaPipeCategory> blendshapes,
    required Matrix? matrix,
    required Size imageSize,
    required FrameRotation rotation,
    required TargetPlatform platform,
  }) {
    final points = [
      for (final l in landmarks)
        toEngineSpace(
          l.x,
          l.y,
          imageSize: imageSize,
          rotation: rotation,
          platform: platform,
        ),
    ];
    return FaceObservation(
      boundingBox: FaceObservation.boundsOf(points),
      points: points,
      topology: topology,
      expressions: {
        for (final shape in blendshapes)
          if (shape.categoryName case final name? when name.isNotEmpty)
            name: shape.score,
      },
      headPose: matrix == null ? null : headPoseFrom(matrix),
    );
  }

  /// A normalized point from MediaPipe, in the pixel space
  /// `ImageToViewMapper` expects on [platform] (see the class comment).
  static Offset toEngineSpace(
    double x,
    double y, {
    required Size imageSize,
    required FrameRotation rotation,
    required TargetPlatform platform,
  }) {
    final w = imageSize.width;
    final h = imageSize.height;
    final px = x * w;
    final py = y * h;
    if (platform != TargetPlatform.android) return Offset(px, py);
    // Turn the input-image position clockwise by [rotation] into the
    // upright image, which is h wide and w tall when sideways.
    return switch (rotation) {
      FrameRotation.deg0 => Offset(px, py),
      FrameRotation.deg90 => Offset(h - py, px),
      FrameRotation.deg180 => Offset(w - px, h - py),
      FrameRotation.deg270 => Offset(py, w - px),
    };
  }

  /// Head angles from MediaPipe's 4×4 face transform (rotation part,
  /// decomposed as yaw about y, pitch about x, roll about z), in degrees.
  static HeadPose headPoseFrom(Matrix m) {
    double r(int row, int column) => m.at(row, column);
    const toDegrees = 180 / math.pi;
    final pitch = math.atan2(r(2, 1), r(2, 2));
    final yaw = math.atan2(
      -r(2, 0),
      math.sqrt(r(2, 1) * r(2, 1) + r(2, 2) * r(2, 2)),
    );
    final roll = math.atan2(r(1, 0), r(0, 0));
    return HeadPose(
      yaw: yaw * toDegrees,
      pitch: pitch * toDegrees,
      roll: roll * toDegrees,
    );
  }

  // Google's FACE_LANDMARKS_CONTOURS is these feature lists joined in this
  // order (MediaPipe's face_mesh_connections), so it can be split by length.
  static const List<(FaceFeature, int)> _contourParts = [
    (FaceFeature.lips, 40),
    (FaceFeature.leftEye, 16),
    (FaceFeature.leftEyebrow, 8),
    (FaceFeature.rightEye, 16),
    (FaceFeature.rightEyebrow, 8),
    (FaceFeature.faceOval, 36),
  ];

  static FaceTopology _buildTopology() {
    const contours = FaceLandmarksConnections.contours;
    final expected = _contourParts.fold<int>(0, (sum, p) => sum + p.$2);
    if (contours.length != expected) {
      // A new MediaPipe release changed the list; fix _contourParts.
      throw StateError(
        'MediaPipe contours have ${contours.length} edges, '
        'expected $expected.',
      );
    }
    final features = <FaceFeature, List<(int, int)>>{};
    var start = 0;
    for (final (feature, length) in _contourParts) {
      features[feature] = contours.sublist(start, start + length);
      start += length;
    }
    features[FaceFeature.leftIris] = FaceLandmarksConnections.leftIris;
    features[FaceFeature.rightIris] = FaceLandmarksConnections.rightIris;

    return FaceTopology(
      pointCount: pointCount,
      features: features,
      mesh: FaceLandmarksConnections.tessellation,
      keyPoints: const {
        // Iris centres; the person's left eye is MediaPipe's "left".
        FaceKeyPoint.leftEye: 473,
        FaceKeyPoint.rightEye: 468,
        FaceKeyPoint.noseTip: 1,
        FaceKeyPoint.mouthLeft: 291,
        FaceKeyPoint.mouthRight: 61,
      },
    );
  }
}
