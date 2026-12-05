part of 'camera_check_bloc.dart';

final class CameraCheckState extends Equatable {
  const CameraCheckState({this.reading = const CameraReading.none()});

  /// The latest reading from the camera.
  final CameraReading reading;

  /// Start session is only enabled once the face is in the oval.
  bool get canStart => reading.faceInPosition;

  @override
  List<Object?> get props => [reading];
}
