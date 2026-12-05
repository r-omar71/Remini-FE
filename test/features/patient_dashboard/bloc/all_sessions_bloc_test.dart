import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/bloc/all_sessions_bloc.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/models/sessions_filter.dart';

import '../../../helpers/pump_app.dart';

SessionSummary _session(DateTime start, int pos, int neu, {int unk = 0}) =>
    SessionSummary(
      id: '$start',
      startTime: start,
      actualDuration: const Duration(minutes: 10),
      status: SessionStatus.completed,
      photosShown: pos + neu + unk,
      positiveCount: pos,
      neutralCount: neu,
      unknownCount: unk,
    );

void main() {
  group('AllSessionsBloc', () {
    blocTest<AllSessionsBloc, AllSessionsState>(
      'loads every session, newest first',
      build: () => AllSessionsBloc(testPatientRepository()),
      act: (bloc) => bloc.add(const AllSessionsStarted()),
      skip: 1,
      verify: (bloc) {
        final sessions = bloc.state.visibleSessions(DateTime.now());
        expect(bloc.state.status, AllSessionsStatus.success);
        expect(sessions, hasLength(8));
        expect(
          sessions.first.startTime.isAfter(sessions.last.startTime),
          isTrue,
        );
      },
    );

    blocTest<AllSessionsBloc, AllSessionsState>(
      'filters to a shorter period',
      build: () => AllSessionsBloc(testPatientRepository()),
      act: (bloc) async {
        bloc.add(const AllSessionsStarted());
        await bloc.stream.firstWhere(
          (s) => s.status == AllSessionsStatus.success,
        );
        bloc.add(const AllSessionsFilterChanged(SessionsFilter.month));
      },
      verify: (bloc) =>
          expect(bloc.state.visibleSessions(DateTime.now()), hasLength(5)),
    );
  });

  test('totals leave unknown reactions out of the percentages', () {
    final totals = SessionTotals([
      _session(DateTime(2026, 12, 3), 7, 3),
      _session(DateTime(2026, 11, 26), 5, 2, unk: 1),
    ]);

    expect(totals.count, 2);
    expect(totals.minutes, 20);
    expect(totals.readReactions, 17);
    expect(totals.percentPositive, 71); // 12 / 17
    expect(totals.percentNeutral, 29); // 5 / 17
  });

  test('groups sessions by month, newest first', () {
    final months = groupByMonth([
      _session(DateTime(2026, 12, 3), 1, 1),
      _session(DateTime(2026, 11, 26), 1, 1),
      _session(DateTime(2026, 11, 19), 1, 1),
    ]);

    expect(months.map((m) => m.month), [
      DateTime(2026, 12),
      DateTime(2026, 11),
    ]);
    expect(months.last.sessions, hasLength(2));
  });
}
