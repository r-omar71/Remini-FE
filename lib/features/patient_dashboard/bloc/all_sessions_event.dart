part of 'all_sessions_bloc.dart';

/// Things that can happen on the All sessions screen.
sealed class AllSessionsEvent extends Equatable {
  const AllSessionsEvent();

  @override
  List<Object?> get props => [];
}

/// The screen opened, or the caregiver tapped "Try again".
final class AllSessionsStarted extends AllSessionsEvent {
  const AllSessionsStarted();
}

/// The caregiver picked another period ("All time", "Last 30 days" ...).
final class AllSessionsFilterChanged extends AllSessionsEvent {
  const AllSessionsFilterChanged(this.filter);

  final SessionsFilter filter;

  @override
  List<Object?> get props => [filter];
}
