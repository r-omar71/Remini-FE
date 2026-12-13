import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('RunSessionBloc', () {
    late StreamController<void> ticks;
    late RunSessionBloc bloc;
    late FakeCameraService camera;
    final api = testApi();

    Future<void> tick([int times = 1]) async {
      for (var i = 0; i < times; i++) {
        ticks.add(null);
        await pumpEventQueue();
      }
    }

    setUp(() {
      ticks = StreamController<void>();
      // Reactions only when the test adds them.
      camera = FakeCameraService(reactionEvery: const Duration(hours: 1));
      bloc = RunSessionBloc(
        sessions: SessionRepository(api),
        patients: testPatientRepository(api),
        camera: camera,
        // 12 mock photos, 2 s each.
        plannedDuration: const Duration(seconds: 24),
        photoDuration: null,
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
      expect(bloc.state.shown.first.readings, hasLength(1));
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

    test('keep going on the End card returns to paused if paused', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      bloc
        ..add(const RunSessionPausePressed())
        ..add(const RunSessionEndPressed())
        ..add(const RunSessionResumePressed());
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.paused);
      expect(camera.isOn, isFalse);

      // From running, keep going runs again.
      bloc
        ..add(const RunSessionResumePressed())
        ..add(const RunSessionEndPressed())
        ..add(const RunSessionResumePressed());
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.running);
      expect(camera.isOn, isTrue);
    });

    test('a quick resume then pause leaves the camera off', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      bloc.add(const RunSessionPausePressed());
      await pumpEventQueue();
      bloc
        ..add(const RunSessionResumePressed())
        ..add(const RunSessionPausePressed());
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.paused);
      expect(camera.isOn, isFalse);
    });

    test('the camera stays on from the camera check into the session', () {
      final check = Object();
      return () async {
        await camera.start(check);
        bloc.add(const RunSessionStarted());
        await Future<void>.delayed(Duration.zero);
        // The camera check closes before the photos have loaded.
        await camera.stop(check);
        expect(camera.isOn, isTrue);
        await pumpEventQueue();
        expect(bloc.state.phase, RunSessionPhase.running);
        expect(camera.isOn, isTrue);
      }();
    });

    test('tapping the corner card swaps the photo and the camera', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      expect(bloc.state.showsCameraLarge, isFalse);
      bloc.add(const RunSessionViewSwapped());
      await pumpEventQueue();
      expect(bloc.state.showsCameraLarge, isTrue);

      // A camera that stops falls back to the photo.
      camera.simulateFailure();
      await pumpEventQueue();
      expect(bloc.state.cameraFocused, isTrue);
      expect(bloc.state.showsCameraLarge, isFalse);

      bloc.add(const RunSessionViewSwapped());
      await pumpEventQueue();
      expect(bloc.state.cameraFocused, isFalse);
    });

    test('the session goes on when the camera fails to start', () async {
      camera.failOnStart = CameraFailure.permissionDenied;
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.running);
      expect(bloc.state.cameraFailure, CameraFailure.permissionDenied);
      await tick();
      expect(bloc.state.elapsed, const Duration(seconds: 1));

      // Pausing and resuming tries the camera again.
      camera.failOnStart = null;
      bloc
        ..add(const RunSessionPausePressed())
        ..add(const RunSessionResumePressed());
      await pumpEventQueue();
      expect(bloc.state.cameraFailure, isNull);
      expect(camera.isOn, isTrue);
    });

    test('the session goes on when the camera stops by itself', () async {
      bloc.add(const RunSessionStarted());
      await pumpEventQueue();
      camera.simulateFailure();
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.running);
      expect(bloc.state.cameraFailure, CameraFailure.unknown);
      expect(bloc.state.camera, const CameraReading.none());
    });
  });

  group('RunSessionBloc closing and saving', () {
    test(
      'leaving while loading starts neither the clock nor the camera',
      () async {
        final camera = FakeCameraService();
        var ticksStarted = false;
        final api = MockPatientApi(latency: const Duration(milliseconds: 30));
        final bloc = RunSessionBloc(
          sessions: SessionRepository(api),
          patients: PatientRepository(api),
          camera: camera,
          ticks: () {
            ticksStarted = true;
            return const Stream.empty();
          },
        )..add(const RunSessionStarted());
        await Future<void>.delayed(Duration.zero);
        await bloc.close();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(ticksStarted, isFalse);
        expect(camera.isOn, isFalse);
      },
    );

    test('a set photo duration gives each photo that long', () async {
      final api = testApi();
      final ticks = StreamController<void>();
      final bloc = RunSessionBloc(
        sessions: SessionRepository(api),
        patients: testPatientRepository(api),
        camera: FakeCameraService(reactionEvery: const Duration(hours: 1)),
        photoDuration: const Duration(seconds: 10),
        ticks: () => ticks.stream,
      )..add(const RunSessionStarted());
      addTearDown(() async {
        await bloc.close();
        await ticks.close();
      });
      await pumpEventQueue();
      final count = bloc.state.photos.length;
      expect(bloc.state.perPhoto, const Duration(seconds: 10));
      expect(bloc.state.plannedDuration, Duration(seconds: 10 * count));
      for (var i = 0; i < 10; i++) {
        ticks.add(null);
        await pumpEventQueue();
      }
      expect(bloc.state.currentIndex, 1);
    });

    test(
      'a session that failed to save cannot be left without asking',
      () async {
        final api = _FailingSaveApi();
        final ticks = StreamController<void>();
        final bloc = RunSessionBloc(
          sessions: SessionRepository(api),
          patients: PatientRepository(api),
          camera: FakeCameraService(reactionEvery: const Duration(hours: 1)),
          ticks: () => ticks.stream,
        )..add(const RunSessionStarted());
        addTearDown(() async {
          await bloc.close();
          await ticks.close();
        });
        await pumpEventQueue();
        bloc
          ..add(const RunSessionEndPressed())
          ..add(const RunSessionEndConfirmed());
        await pumpEventQueue();
        expect(bloc.state.phase, RunSessionPhase.finished);
        expect(bloc.state.saveStatus, SaveStatus.failed);
        expect(bloc.state.canLeave, isFalse);

        api.failSaves = false;
        bloc.add(const RunSessionSaveRetried());
        await pumpEventQueue();
        expect(bloc.state.saveStatus, SaveStatus.saved);
        expect(bloc.state.canLeave, isTrue);
      },
    );
  });
}

class _FailingSaveApi extends MockPatientApi {
  _FailingSaveApi() : super(latency: Duration.zero);

  var failSaves = true;

  @override
  Future<void> saveSession(Map<String, Object?> body) async {
    if (failSaves) throw Exception('offline');
    return super.saveSession(body);
  }
}
