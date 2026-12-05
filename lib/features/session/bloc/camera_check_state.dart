part of 'camera_check_bloc.dart';

final class CameraCheckState extends Equatable {
  const CameraCheckState({
    this.reading = const CameraReading.none(),
    this.failure,
  });

  /// The latest reading from the camera.
  final CameraReading reading;

  /// Set when the camera couldn't start or stopped by itself.
  final CameraFailure? failure;

  /// Start session is only enabled once the face is in the oval.
  bool get canStart => failure == null && reading.faceInPosition;

  @override
  List<Object?> get props => [reading, failure];
}
