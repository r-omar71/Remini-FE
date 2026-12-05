import 'package:equatable/equatable.dart';

/// What the camera sees right now.
///
/// Sprint 1 checks the face position only (screens 1c and 1d). Distance,
/// lighting and stillness checks come in a later sprint.
///
/// Comes from a `CameraService`: a fake one today, the real camera and face
/// tracking (ARP-96) later. Only these results leave the camera code; no
/// image is ever stored or sent (NFR-4).
class CameraReading extends Equatable {
  const CameraReading({this.faceDetected = false, this.faceInPosition = false});

  /// No camera yet: no face.
  const CameraReading.none() : faceDetected = false, faceInPosition = false;

  /// Whether a face is in view at all.
  final bool faceDetected;

  /// Whether the face sits inside the oval.
  final bool faceInPosition;

  @override
  List<Object?> get props => [faceDetected, faceInPosition];
}
