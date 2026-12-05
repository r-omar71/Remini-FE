import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('RunSessionBloc', () {
    late StreamController<void> ticks;
    late RunSessionBloc bloc;
    final api = testApi();

    Future<void> tick([int times = 1]) async {
      for (var i = 0; i < times; i++) {
        ticks.add(null);
        await pumpEventQueue();
      }
    }

    setUp(() {
      ticks = StreamController<void>();
      bloc = RunSessionBloc(
        sessions: SessionRepository(api),
        patients: testPatientRepository(api),
        // Reactions only when the test adds them.
        camera: FakeCameraService(reactionEvery: const Duration(hours: 1)),
        // 12 mock photos, 2 s each.
        plannedDuration: const Duration(seconds: 24),
        ticks: () => ticks.stream,
      );
    });

    tearDown(() async {
      await bloc.close();
      await ticks.close();
    });

    test('shows the photos one by one and records reactions', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.running);
      expect(bloc.state.currentIndex, 0);

      bloc.add(const RunSessionReactionRead(ReactionLabel.positive));
      await tick(2);
      expect(bloc.state.currentIndex, 1);
      expect(bloc.state.elapsed, const Duration(seconds: 2));
      expect(bloc.state.shown.first.reactions, hasLength(1));
    });

    test('a paused session does not move on', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      bloc.add(const RunSessionPausePressed());
      await tick(5);
      expect(bloc.state.phase, RunSessionPhase.paused);
      expect(bloc.state.elapsed, Duration.zero);

      bloc.add(const RunSessionResumePressed());
      await tick();
      expect(bloc.state.elapsed, const Duration(seconds: 1));
    });

    test('ending early saves the session as ended_early', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      bloc.add(const RunSessionReactionRead(ReactionLabel.neutral));
      await tick(3);
      bloc
        ..add(const RunSessionEndPressed())
        ..add(const RunSessionEndConfirmed());
      await pumpEventQueue();

      expect(bloc.state.phase, RunSessionPhase.finished);
      expect(bloc.state.saveStatus, SaveStatus.saved);
      final record = bloc.state.record!;
      expect(record.status, SessionStatus.endedEarly);
      expect(record.shownPhotos, hasLength(2));
      expect(record.toJson()['actual_duration'], 3);

      // The mock backend now lists it first.
      final sessions = await testPatientRepository(api)
          .getSessions(AppConfig.testPatientId);
      expect(sessions.first.id, record.sessionId);
      expect(sessions.first.status, SessionStatus.endedEarly);
    });

    test('finishes by itself when the time is up', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      await tick(24);
      expect(bloc.state.phase, RunSessionPhase.finished);
      expect(bloc.state.record!.status, SessionStatus.completed);
      expect(bloc.state.record!.shownPhotos, hasLength(12));
    });
  });
}
