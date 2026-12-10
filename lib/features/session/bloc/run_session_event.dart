part of 'run_session_bloc.dart';

sealed class RunSessionEvent extends Equatable {
  const RunSessionEvent();

  @override
  List<Object?> get props => [];
}

/// The session screen opened: load the patient and the photos, then start.
final class RunSessionStarted extends RunSessionEvent {
  const RunSessionStarted();
}

/// One second passed.
final class RunSessionTicked extends RunSessionEvent {
  const RunSessionTicked();
}

/// The camera read a reaction to the photo on screen.
final class RunSessionReactionRead extends RunSessionEvent {
  const RunSessionReactionRead(this.label);

  final ReactionLabel label;

  @override
  List<Object?> get props => [label];
}

/// New reading for the small camera card.
final class RunSessionCameraChanged extends RunSessionEvent {
  const RunSessionCameraChanged(this.reading);

  final CameraReading reading;

  @override
  List<Object?> get props => [reading];
}

/// The caregiver tapped the photo: show or hide the controls.
final class RunSessionControlsToggled extends RunSessionEvent {
  const RunSessionControlsToggled();
}

/// The corner card was tapped: swap the photo and the live camera view.
final class RunSessionViewSwapped extends RunSessionEvent {
  const RunSessionViewSwapped();
}

final class RunSessionPausePressed extends RunSessionEvent {
  const RunSessionPausePressed();
}

/// Resume after a pause, or "keep going" on the End session card (which
/// goes back to paused if the session was paused when the card opened).
final class RunSessionResumePressed extends RunSessionEvent {
  const RunSessionResumePressed();
}

/// The stop button: asks first (End session card).
final class RunSessionEndPressed extends RunSessionEvent {
  const RunSessionEndPressed();
}

/// "End session" on the card: end early and save what was read so far.
final class RunSessionEndConfirmed extends RunSessionEvent {
  const RunSessionEndConfirmed();
}

/// Saving failed and the caregiver tapped Try again.
final class RunSessionSaveRetried extends RunSessionEvent {
  const RunSessionSaveRetried();
}

/// The camera couldn't start, or stopped by itself.
final class _CameraFailed extends RunSessionEvent {
  const _CameraFailed(this.failure);

  final CameraFailure failure;

  @override
  List<Object?> get props => [failure];
}
