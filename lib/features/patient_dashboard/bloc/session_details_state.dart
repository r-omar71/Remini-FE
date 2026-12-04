part of 'session_details_bloc.dart';

enum SessionDetailsStatus { loading, success, failure }

class SessionDetailsState extends Equatable {
  const SessionDetailsState({
    this.status = SessionDetailsStatus.loading,
    this.patient,
    this.details,
    this.errorCode,
  });

  final SessionDetailsStatus status;
  final Patient? patient;
  final SessionDetails? details;

  /// Backend error code (e.g. `session_not_found`); the page translates it.
  final String? errorCode;

  SessionDetailsState copyWith({
    SessionDetailsStatus? status,
    Patient? patient,
    SessionDetails? details,
    String? errorCode,
  }) => SessionDetailsState(
    status: status ?? this.status,
    patient: patient ?? this.patient,
    details: details ?? this.details,
    errorCode: errorCode,
  );

  @override
  List<Object?> get props => [status, patient, details, errorCode];
}
