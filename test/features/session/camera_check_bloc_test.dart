import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/session/bloc/camera_check_bloc.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';

/// Waits for the fake camera's two check steps, however long the timers
/// take on a busy machine (a fixed wait failed under load).
Future<void> _untilCanStart(CameraCheckBloc bloc) async {
  if (bloc.state.canStart) return;
  await bloc.stream
      .firstWhere((s) => s.canStart)
      .timeout(const Duration(seconds: 10));
}

void main() {
  group('CameraCheckBloc', () {
    test('shows why the camera did not start, and retries', () async {
      final camera = FakeCameraService(
        checkStep: const Duration(milliseconds: 10),
        failOnStart: CameraFailure.permissionDenied,
      );
      final bloc = CameraCheckBloc(camera)..add(const CameraCheckStarted());
      addTearDown(bloc.close);
      await pumpEventQueue();
      expect(bloc.state.failure, CameraFailure.permissionDenied);
      expect(bloc.state.canStart, isFalse);

      camera.failOnStart = null;
      bloc.add(const CameraCheckRetried());
      await _untilCanStart(bloc);
      expect(bloc.state.failure, isNull);
      expect(bloc.state.canStart, isTrue);
    });

    test('shows a failure when the camera stops by itself', () async {
      final camera = FakeCameraService(
        checkStep: const Duration(milliseconds: 10),
      );
      final bloc = CameraCheckBloc(camera)..add(const CameraCheckStarted());
      addTearDown(bloc.close);
      await _untilCanStart(bloc);
      expect(bloc.state.canStart, isTrue);

      camera.simulateFailure();
      await pumpEventQueue();
      expect(bloc.state.failure, CameraFailure.unknown);
      expect(bloc.state.canStart, isFalse);
    });

    test('lets go of the camera when closed', () async {
      final camera = FakeCameraService();
      final bloc = CameraCheckBloc(camera)..add(const CameraCheckStarted());
      await pumpEventQueue();
      await bloc.close();
      expect(camera.isOn, isFalse);
    });
  });
}
