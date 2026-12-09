import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';
import 'package:remini/features/face_tracking/domain/image_rotation.dart';

void main() {
  FrameRotation? rotate({
    TargetPlatform platform = TargetPlatform.android,
    int sensor = 270,
    CameraLensDirection lens = CameraLensDirection.front,
    DeviceOrientation device = DeviceOrientation.portraitUp,
  }) {
    return imageRotation(
      platform: platform,
      sensorOrientation: sensor,
      lensDirection: lens,
      deviceOrientation: device,
    );
  }

  group('imageRotation', () {
    test('iOS uses the sensor angle only', () {
      expect(
        rotate(
          platform: TargetPlatform.iOS,
          sensor: 90,
          device: DeviceOrientation.landscapeLeft,
        ),
        FrameRotation.deg90,
      );
    });

    test('Android front camera adds the device angle', () {
      expect(rotate(), FrameRotation.deg270);
      expect(
        rotate(device: DeviceOrientation.landscapeLeft),
        FrameRotation.deg0,
      );
    });

    test('Android back camera subtracts the device angle', () {
      expect(
        rotate(sensor: 90, lens: CameraLensDirection.back),
        FrameRotation.deg90,
      );
      expect(
        rotate(
          sensor: 90,
          lens: CameraLensDirection.back,
          device: DeviceOrientation.landscapeLeft,
        ),
        FrameRotation.deg0,
      );
    });

    test('returns null on platforms without ML Kit', () {
      expect(rotate(platform: TargetPlatform.macOS), isNull);
    });
  });
}
