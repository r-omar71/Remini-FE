import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/face_tracking/data/face_tracker.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/session/bloc/camera_check_bloc.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/face_tracking_camera_service.dart';

import '../../helpers/fake_face_tracker.dart';
import '../../helpers/fixtures.dart';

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
}
