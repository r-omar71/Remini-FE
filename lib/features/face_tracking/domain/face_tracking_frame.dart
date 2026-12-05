import 'dart:ui' show Size;

import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:equatable/equatable.dart';
import 'package:remini/features/face_tracking/domain/face_observation.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

/// The result of analysing one camera frame.
///
/// Holds the faces found plus everything needed to draw them on screen
/// (image size, rotation, which camera). Camera pixels are **not** kept here:
/// frames are analysed and dropped (see docs/decisions/0002).
class FaceTrackingFrame extends Equatable {
  const FaceTrackingFrame({
    required this.faces,
    required this.imageSize,
    required this.rotation,
    required this.lensDirection,
    required this.processingTime,
    required this.capturedAt,
    this.isHeld = false,
  });

  /// Faces found in this frame. Empty when nobody is in view.
  final List<FaceObservation> faces;

  /// Size of the camera image in pixels, before rotation.
  final Size imageSize;

  /// How the image had to be rotated to be upright.
  final FrameRotation rotation;

  final CameraLensDirection lensDirection;

  /// How long the face engine took to analyse the frame.
  final Duration processingTime;

  final DateTime capturedAt;

  /// True when the engine found no face in this frame and [faces] repeats the
  /// last one seen, so a single missed frame doesn't make the face blink out
  /// (see `FaceSmoother`).
  final bool isHeld;

  /// The largest face in view, which is the person sitting in front of the
  /// tablet in a normal session. `null` when no face was found.
  FaceObservation? get primaryFace {
    if (faces.isEmpty) return null;
    return faces.reduce((a, b) => _area(a) >= _area(b) ? a : b);
  }

  static double _area(FaceObservation face) =>
      face.boundingBox.width * face.boundingBox.height;

  FaceTrackingFrame copyWith({List<FaceObservation>? faces, bool? isHeld}) {
    return FaceTrackingFrame(
      faces: faces ?? this.faces,
      imageSize: imageSize,
      rotation: rotation,
      lensDirection: lensDirection,
      processingTime: processingTime,
      capturedAt: capturedAt,
      isHeld: isHeld ?? this.isHeld,
    );
  }

  @override
  List<Object?> get props => [
    faces,
    imageSize,
    rotation,
    lensDirection,
    processingTime,
    capturedAt,
    isHeld,
  ];
}
