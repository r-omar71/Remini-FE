part of 'all_sessions_bloc.dart';

enum AllSessionsStatus { loading, success, failure }

/// One month of sessions, e.g. "December 2026", newest first.
class SessionMonth extends Equatable {
  const SessionMonth({required this.month, required this.sessions});

  /// The first day of the month (local time).
  final DateTime month;
  final List<SessionSummary> sessions;

  @override
  List<Object?> get props => [month, sessions];
}

class AllSessionsState extends Equatable {
  const AllSessionsState({
    this.status = AllSessionsStatus.loading,
    this.patient,
    this.sessions = const [],
    this.filter = SessionsFilter.allTime,
    this.errorCode,
  });

  final AllSessionsStatus status;
  final Patient? patient;

  /// Every loaded session, newest first.
  final List<SessionSummary> sessions;
  final SessionsFilter filter;

  /// Backend error code (e.g. `patient_not_found`); the page translates it.
  final String? errorCode;

  /// Sessions inside [filter], newest first.
  List<SessionSummary> visibleSessions(DateTime now) =>
      sessions.where((s) => filter.includes(s.startTime, now)).toList();

  AllSessionsState copyWith({
    AllSessionsStatus? status,
    Patient? patient,
    List<SessionSummary>? sessions,
    SessionsFilter? filter,
    String? errorCode,
  }) => AllSessionsState(
    status: status ?? this.status,
    patient: patient ?? this.patient,
    sessions: sessions ?? this.sessions,
    filter: filter ?? this.filter,
    errorCode: errorCode,
  );

  @override
  List<Object?> get props => [status, patient, sessions, filter, errorCode];
}

/// Totals for the cards on the start side of the screen.
class SessionTotals {
  SessionTotals(List<SessionSummary> sessions)
    : count = sessions.length,
      minutes =
          (sessions.fold<int>(0, (sum, s) => sum + s.actualDuration.inSeconds) /
                  60)
              .round(),
      positive = sessions.fold(0, (sum, s) => sum + s.positiveCount),
      neutral = sessions.fold(0, (sum, s) => sum + s.neutralCount),
      readReactions = sessions.fold(0, (sum, s) => sum + s.readReactions);

  final int count;
  final int minutes;
  final int positive;
  final int neutral;

  /// Reactions where a face was read (unknown left out), the same rule as
  /// each session's percentages.
  final int readReactions;

  int get percentPositive => _percent(positive);
  int get percentNeutral => _percent(neutral);

  int _percent(int part) =>
      readReactions == 0 ? 0 : (part * 100 / readReactions).round();
}

/// Groups sessions (newest first) by calendar month.
List<SessionMonth> groupByMonth(List<SessionSummary> sessions) {
  final months = <SessionMonth>[];
  for (final session in sessions) {
    final month = DateTime(session.startTime.year, session.startTime.month);
    if (months.isNotEmpty && months.last.month == month) {
      months.last.sessions.add(session);
    } else {
      months.add(SessionMonth(month: month, sessions: [session]));
    }
  }
  return months;
}
