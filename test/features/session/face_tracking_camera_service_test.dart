import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/face_tracking/data/face_tracker.dart';
import 'package:remini/features/face_tracking/domain/face_observation.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/bloc/camera_check_bloc.dart';
import 'package:remini/features/session/bloc/run_session_bloc.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/models/live_smile.dart';
import 'package:remini/features/session/models/smile_rule.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/face_tracking_camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';

import '../../helpers/fake_face_tracker.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeFaceTracker tracker;
  late FaceTrackingCameraService camera;
  final centred = fakeFrame(
    faces: [
      fakeFace(
        box: Rect.fromCenter(
          center: const Offset(320, 216),
          width: 200,
          height: 280,
        ),
      ),
    ],
  );
  final corner = fakeFrame(
    faces: [fakeFace(box: const Rect.fromLTWH(20, 20, 150, 200))],
  );

  setUp(() {
    tracker = FakeFaceTracker();
    camera = FaceTrackingCameraService(
      tracker: tracker,
      platform: TargetPlatform.iOS,
    );
  });

  tearDown(() => camera.dispose());

  Future<void> send(List<FaceTrackingFrame> frames) async {
    for (final f in frames) {
      tracker.emit(f);
      await pumpEventQueue();
    }
  }

  test('runs the tracker while anyone holds the camera', () async {
    final check = Object();
    final session = Object();
    await camera.start(check);
    await camera.start(session);
    expect(tracker.startCalls, 1);
    await camera.stop(check);
    expect(tracker.stopCalls, 0);
    await camera.stop(session);
    expect(tracker.stopCalls, 1);
  });

  test('a hand-over while the camera is opening keeps it on', () async {
    final check = Object();
    final session = Object();
    final opening = camera.start(check);
    // The session takes it and the check lets go before it has opened.
    final taking = camera.start(session);
    final leaving = camera.stop(check);
    await Future.wait([opening, taking, leaving]);
    expect(tracker.startCalls, 1);
    expect(tracker.stopCalls, 0);
  });

  test('publishes a reading once it has held for a few frames', () async {
    final readings = <CameraReading>[];
    final sub = camera.readings.listen(readings.add);
    addTearDown(sub.cancel);
    await camera.start(Object());

    await send([centred, centred]);
    expect(readings, isEmpty);
    await send([centred]);
    expect(readings, [
      const CameraReading(faceDetected: true, faceInPosition: true),
    ]);

    // A single odd frame doesn't make it flicker.
    await send([corner, centred, centred, centred]);
    expect(readings, hasLength(1));
  });

  test('a failed start says why, and can be retried', () async {
    tracker.startError = const FaceTrackerException(
      FaceTrackerFailure.permissionDenied,
    );
    final user = Object();
    await expectLater(
      camera.start(user),
      throwsA(
        isA<CameraServiceException>().having(
          (e) => e.failure,
          'failure',
          CameraFailure.permissionDenied,
        ),
      ),
    );
    tracker.startError = null;
    await camera.start(user);
    expect(tracker.startCalls, 2);
  });

  test('reports a tracker that stopped by itself, then restarts', () async {
    final errors = <Object>[];
    final sub = camera.readings.listen((_) {}, onError: errors.add);
    addTearDown(sub.cancel);
    final user = Object();
    await camera.start(user);

    tracker.emitError(const FaceTrackerException(FaceTrackerFailure.unknown));
    await pumpEventQueue();
    expect(errors.single, isA<CameraServiceException>());

    // One bad frame is not a failure.
    tracker.emitError(StateError('bad frame'));
    await pumpEventQueue();
    expect(errors, hasLength(1));

    await camera.start(user);
    expect(tracker.startCalls, 2);
  });

  test('the camera check unlocks Start session with a centred face', () async {
    final bloc = CameraCheckBloc(camera)..add(const CameraCheckStarted());
    addTearDown(bloc.close);
    await pumpEventQueue();
    expect(bloc.state.canStart, isFalse);
    await send([centred, centred, centred]);
    expect(bloc.state.canStart, isTrue);
  });

  group('reactions (smile rule)', () {
    final t0 = DateTime.utc(2026, 12, 10, 10);
    const frameGap = Duration(milliseconds: 100); // 10 frames a second.

    FaceTrackingFrame frameAt(
      int i, {
      double? smile,
      HeadPose? pose,
      bool face = true,
      bool held = false,
    }) {
      final frame = fakeFrame(
        capturedAt: t0.add(frameGap * i),
        faces: face
            ? [
                fakeFace(
                  expressions: smile == null
                      ? const {}
                      : {'mouthSmileLeft': smile, 'mouthSmileRight': smile},
                  headPose: pose,
                ),
              ]
            : const [],
      );
      return held ? frame.copyWith(isHeld: true) : frame;
    }

    /// Sends frames [from] to [to] (exclusive), built by [build].
    Future<void> sendRange(
      int from,
      int to,
      FaceTrackingFrame Function(int i) build,
    ) => send([for (var i = from; i < to; i++) build(i)]);

    List<ReactionLabel> listen() {
      final labels = <ReactionLabel>[];
      final sub = camera.reactions.listen(labels.add);
      addTearDown(sub.cancel);
      return labels;
    }

    test('saves its labels as smile-v1', () {
      expect(camera.modelVersion, 'smile-v1');
    });

    test('reads one label every two seconds of frames', () async {
      final labels = listen();
      await camera.start(Object());

      // 0-2 s smiling, 2-4 s resting face, 4-6 s nobody in view.
      await sendRange(0, 20, (i) => frameAt(i, smile: 0.8));
      expect(labels, isEmpty);
      await sendRange(20, 40, (i) => frameAt(i, smile: 0.05));
      await sendRange(40, 61, (i) => frameAt(i, face: false));
      expect(labels, [
        ReactionLabel.positive,
        ReactionLabel.neutral,
        ReactionLabel.unknown,
      ]);
    });

    test('a face turned away or without smile values is unknown', () async {
      final labels = listen();
      await camera.start(Object());
      await sendRange(
        0,
        20,
        (i) => frameAt(
          i,
          smile: 0.9,
          pose: const HeadPose(yaw: 60, pitch: 0, roll: 0),
        ),
      );
      await sendRange(20, 41, (i) => frameAt(i));
      expect(labels, [ReactionLabel.unknown, ReactionLabel.unknown]);
    });

    test('a held frame (the engine lost the face) is not read', () async {
      final labels = listen();
      await camera.start(Object());
      await sendRange(0, 21, (i) => frameAt(i, smile: 0.9, held: true));
      expect(labels, [ReactionLabel.unknown]);
    });

    test('reads nothing while the camera is off, and starts afresh', () async {
      final labels = listen();
      final user = Object();
      await camera.start(user);
      await sendRange(0, 15, (i) => frameAt(i, smile: 0.9));
      await camera.stop(user);
      // Frames still arriving after the stop are ignored.
      await sendRange(15, 40, (i) => frameAt(i, smile: 0.9));
      expect(labels, isEmpty);

      // The 1.5 s before the stop is not counted in the next reading.
      await camera.start(user);
      await sendRange(40, 61, (i) => frameAt(i, smile: 0.05));
      expect(labels, [ReactionLabel.neutral]);
    });

    test('shows the live smile score every frame, none when off', () async {
      final user = Object();
      expect(camera.liveSmile.value, isNull);
      await camera.start(user);
      await send([frameAt(0, smile: 0.8)]);
      final live = camera.liveSmile.value!;
      expect(live.readability, FaceReadability.readable);
      expect(live.score, closeTo(0.8, 1e-9));
      expect(live.label, ReactionLabel.positive);
      expect(live.smileOn, SmileRuleConfig.standard.smileOn);
      expect(live.smileOff, SmileRuleConfig.standard.smileOff);

      await send([
        frameAt(
          1,
          smile: 0.8,
          pose: const HeadPose(yaw: 60, pitch: 0, roll: 0),
        ),
      ]);
      expect(camera.liveSmile.value!.readability, FaceReadability.headTurned);
      expect(camera.liveSmile.value!.label, ReactionLabel.unknown);
      await send([frameAt(2, face: false)]);
      expect(camera.liveSmile.value!.readability, FaceReadability.noFace);

      await camera.stop(user);
      expect(camera.liveSmile.value, isNull);
    });

    test('a tracker that stopped by itself drops the half reading', () async {
      final labels = listen();
      final sub = camera.readings.listen((_) {}, onError: (Object _) {});
      addTearDown(sub.cancel);
      final user = Object();
      await camera.start(user);
      await sendRange(0, 15, (i) => frameAt(i, smile: 0.9));
      tracker.emitError(const FaceTrackerException(FaceTrackerFailure.unknown));
      await pumpEventQueue();

      await camera.start(user);
      await sendRange(40, 61, (i) => frameAt(i, smile: 0.05));
      expect(labels, [ReactionLabel.neutral]);
    });

    test('a session saves the smile rule\'s reactions', () async {
      final api = testApi();
      final ticks = StreamController<void>();
      final bloc = RunSessionBloc(
        sessions: SessionRepository(api),
        patients: testPatientRepository(api),
        camera: camera,
        plannedDuration: const Duration(seconds: 24),
        photoDuration: null,
        ticks: () => ticks.stream,
      )..add(const RunSessionStarted());
      addTearDown(() async {
        await bloc.close();
        await ticks.close();
      });
      await pumpEventQueue();
      expect(bloc.state.phase, RunSessionPhase.running);

      // Six seconds of smiling while the first photo is on screen.
      await sendRange(0, 61, (i) => frameAt(i, smile: 0.8));
      bloc
        ..add(const RunSessionEndPressed())
        ..add(const RunSessionEndConfirmed());
      await pumpEventQueue();

      final record = bloc.state.record!;
      expect(record.modelVersion, 'smile-v1');
      expect(record.shownPhotos.first.readings, hasLength(3));
      expect(record.shownPhotos.first.reaction?.label, ReactionLabel.positive);
      final json = record.toJson();
      final memories = json['session_memories']! as List<Object?>;
      expect(
        (memories.first! as Map<String, Object?>)['reaction'],
        containsPair('emotion_type', 'positive'),
      );
    });
  });
}
