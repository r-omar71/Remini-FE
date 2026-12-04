part of 'patient_dashboard_bloc.dart';

/// Things that can happen on the dashboard.
sealed class PatientDashboardEvent extends Equatable {
  const PatientDashboardEvent();

  @override
  List<Object?> get props => [];
}

/// The dashboard opened, or the caregiver tapped "Try again".
final class PatientDashboardStarted extends PatientDashboardEvent {
  const PatientDashboardStarted();
}

/// The caregiver pulled down to refresh.
final class PatientDashboardRefreshed extends PatientDashboardEvent {
  const PatientDashboardRefreshed();
}

/// The caregiver picked another period for the trend chart.
final class PatientDashboardRangeChanged extends PatientDashboardEvent {
  const PatientDashboardRangeChanged(this.range);

  final TrendRange range;

  @override
  List<Object?> get props => [range];
}
