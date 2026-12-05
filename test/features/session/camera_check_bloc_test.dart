import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/session/bloc/camera_check_bloc.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';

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
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.failure, isNull);
      expect(bloc.state.canStart, isTrue);
    });

    test('shows a failure when the camera stops by itself', () async {
      final camera = FakeCameraService(
        checkStep: const Duration(milliseconds: 10),
      );
      final bloc = CameraCheckBloc(camera)..add(const CameraCheckStarted());
      addTearDown(bloc.close);
      await Future<void>.delayed(const Duration(milliseconds: 50));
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
