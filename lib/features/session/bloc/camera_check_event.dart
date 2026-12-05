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

/// The camera failed and the caregiver tapped Try again.
final class CameraCheckRetried extends CameraCheckEvent {
  const CameraCheckRetried();
}

final class _ReadingReceived extends CameraCheckEvent {
  const _ReadingReceived(this.reading);

  final CameraReading reading;

  @override
  List<Object?> get props => [reading];
}

final class _CameraFailed extends CameraCheckEvent {
  const _CameraFailed(this.failure);

  final CameraFailure failure;

  @override
  List<Object?> get props => [failure];
}
