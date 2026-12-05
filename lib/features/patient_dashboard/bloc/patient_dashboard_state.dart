part of 'patient_dashboard_bloc.dart';

enum PatientDashboardStatus { loading, success, failure }

class PatientDashboardState extends Equatable {
  const PatientDashboardState({
    this.status = PatientDashboardStatus.loading,
    this.patient,
    this.caregiver,
    this.memoryBankSize = 0,
    this.sessions = const [],
    this.range = TrendRange.month,
    this.errorCode,
  });

  final PatientDashboardStatus status;
  final Patient? patient;
  final Caregiver? caregiver;
  final int memoryBankSize;

  /// All loaded sessions, newest first.
  final List<SessionSummary> sessions;

  /// Period shown on the trend chart.
  final TrendRange range;

  /// Backend error code (e.g. `patient_not_found`); the page translates it.
  final String? errorCode;

  /// The list under "Recent sessions".
  List<SessionSummary> get recentSessions => sessions.take(3).toList();

  /// Sessions inside [range], oldest first (left to right in English).
  List<SessionSummary> trendSessions(DateTime now) {
    final from = range.startFrom(now);
    return sessions.where((s) => s.startTime.isAfter(from)).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  PatientDashboardState copyWith({
    PatientDashboardStatus? status,
    Patient? patient,
    Caregiver? caregiver,
    int? memoryBankSize,
    List<SessionSummary>? sessions,
    TrendRange? range,
    String? errorCode,
  }) => PatientDashboardState(
    status: status ?? this.status,
    patient: patient ?? this.patient,
    caregiver: caregiver ?? this.caregiver,
    memoryBankSize: memoryBankSize ?? this.memoryBankSize,
    sessions: sessions ?? this.sessions,
    range: range ?? this.range,
    errorCode: errorCode,
  );

  @override
  List<Object?> get props => [
    status,
    patient,
    caregiver,
    memoryBankSize,
    sessions,
    range,
    errorCode,
  ];
}
