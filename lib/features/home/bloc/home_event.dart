part of 'home_bloc.dart';

/// Things that can happen on the dashboard.
sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// The dashboard opened, or the caregiver tapped "Try again".
final class HomeStarted extends HomeEvent {
  const HomeStarted();
}

/// The caregiver pulled down to refresh.
final class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}

/// The caregiver picked another period for the trend chart.
final class HomeRangeChanged extends HomeEvent {
  const HomeRangeChanged(this.range);

  final TrendRange range;

  @override
  List<Object?> get props => [range];
}
