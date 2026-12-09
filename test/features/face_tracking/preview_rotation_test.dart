import 'dart:ui' show Size;

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';
import 'package:remini/features/face_tracking/domain/preview_rotation.dart';

void main() {
  int turns({
    TargetPlatform platform = TargetPlatform.iOS,
    Size imageSize = const Size(640, 480),
    DeviceOrientation device = DeviceOrientation.portraitUp,
    FrameRotation rotation = FrameRotation.deg90,
  }) {
    return previewQuarterTurns(
      platform: platform,
      imageSize: imageSize,
      deviceOrientation: device,
      rotation: rotation,
    );
  }

  group('previewQuarterTurns', () {
    test('turns a sideways iOS frame upright while held in portrait', () {
      expect(turns(), 1);
    });

    test('leaves an iOS frame alone when it already matches the screen', () {
      expect(turns(imageSize: const Size(480, 640)), 0);
      expect(turns(device: DeviceOrientation.landscapeLeft), 0);
    });

    test('uses the frame rotation for the number of turns', () {
      expect(turns(rotation: FrameRotation.deg270), 3);
    });

    test('never turns on Android, CameraPreview handles it there', () {
      expect(turns(platform: TargetPlatform.android), 0);
    });
  });
}
