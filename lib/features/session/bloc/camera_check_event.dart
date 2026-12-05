part of 'camera_check_bloc.dart';

sealed class CameraCheckEvent extends Equatable {
  const CameraCheckEvent();

  @override
  List<Object?> get props => [];
}

/// The camera check screen opened: turn the camera on and watch it.
final class CameraCheckStarted extends CameraCheckEvent {
  const CameraCheckStarted();
}
