part of 'session_details_bloc.dart';

/// Things that can happen on the session details screen.
sealed class SessionDetailsEvent extends Equatable {
  const SessionDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// The screen opened, or the caregiver tapped "Try again".
final class SessionDetailsStarted extends SessionDetailsEvent {
  const SessionDetailsStarted();
}
