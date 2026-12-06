import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/repository/face_framing.dart';

import '../../helpers/fixtures.dart';

void main() {
  // A 640×480 front-camera frame fills the 4:3 box exactly: 160 px per unit.
  // The oval's centre is at (2, 1.35) units = (320, 216) px, and it's about
  // 304 px tall.
  CameraReading read(Rect box, {Size imageSize = const Size(640, 480)}) =>
      FaceFraming.readingFor(
        FaceTrackingFrame(
          faces: [fakeFace(box: box)],
          imageSize: imageSize,
          rotation: FrameRotation.deg0,
          lensDirection: CameraLensDirection.front,
          processingTime: Duration.zero,
          capturedAt: DateTime(2026),
        ),
        platform: TargetPlatform.iOS,
        previewQuarterTurns: 0,
      );

  test('no face: nothing detected', () {
    expect(
      FaceFraming.readingFor(
        fakeFrame(faces: const []),
        platform: TargetPlatform.iOS,
        previewQuarterTurns: 0,
      ),
      const CameraReading.none(),
    );
  });

  test('a face centred in the oval is in position', () {
    final reading = read(
      Rect.fromCenter(center: const Offset(320, 216), width: 200, height: 280),
    );
    expect(reading.faceDetected, isTrue);
    expect(reading.faceInPosition, isTrue);
  });

  test('a face in the corner is detected but not in position', () {
    final reading = read(const Rect.fromLTWH(20, 20, 150, 200));
    expect(reading.faceDetected, isTrue);
    expect(reading.faceInPosition, isFalse);
  });

  test('a face that is too small (too far away) is not in position', () {
    final reading = read(
      Rect.fromCenter(center: const Offset(320, 216), width: 60, height: 80),
    );
    expect(reading.faceInPosition, isFalse);
  });

  test('the front camera is mirrored, like the preview', () {
    final box = FaceFraming.faceInBox(
      const [Offset(100, 240)],
      frame: fakeFrame(),
      platform: TargetPlatform.iOS,
      previewQuarterTurns: 0,
    );
    // x = (640 - 100) / 160.
    expect(box.left, closeTo(3.375, 1e-9));
    expect(box.top, closeTo(1.5, 1e-9));
  });

  test('mesh points on a real-size preview match the check box', () {
    final points = FaceFraming.pointsInBox(
      const [Offset(100, 240)],
      frame: fakeFrame(),
      platform: TargetPlatform.iOS,
      previewQuarterTurns: 0,
      box: const Size(800, 600),
    );
    // The same spot as in the 4 x 3 check box, scaled by 200.
    expect(points.single.dx, closeTo(675, 1e-9));
    expect(points.single.dy, closeTo(300, 1e-9));
  });

  test('a wider picture is cropped at the sides, like the preview', () {
    final frame = FaceTrackingFrame(
      faces: const [],
      imageSize: const Size(1280, 720),
      rotation: FrameRotation.deg0,
      lensDirection: CameraLensDirection.front,
      processingTime: Duration.zero,
      capturedAt: DateTime(2026),
    );
    Rect at(Offset p) => FaceFraming.faceInBox(
      [p],
      frame: frame,
      platform: TargetPlatform.iOS,
      previewQuarterTurns: 0,
    );
    // The centre stays in the centre...
    expect(at(const Offset(640, 360)).center.dx, closeTo(2, 1e-9));
    expect(at(const Offset(640, 360)).center.dy, closeTo(1.5, 1e-9));
    // ...and the image's edge falls outside the 4-unit-wide box.
    expect(at(const Offset(0, 360)).left, greaterThan(4));
  });

  test('the picture shape follows rotation and the iOS sideways fix', () {
    const image = Size(640, 480);
    expect(
      FaceFraming.previewContentSize(
        imageSize: image,
        swapAxes: false,
        quarterTurns: 0,
      ),
      image,
    );
    expect(
      FaceFraming.previewContentSize(
        imageSize: image,
        swapAxes: true,
        quarterTurns: 0,
      ),
      const Size(480, 640),
    );
    expect(
      FaceFraming.previewContentSize(
        imageSize: image,
        swapAxes: false,
        quarterTurns: 1,
      ),
      const Size(480, 640),
    );
  });

  test('a turned preview turns the face with it', () {
    // Sideways iOS frame turned a quarter clockwise, as RotatedBox does:
    // the image's top-left corner ends up at the top right.
    final frame = FaceTrackingFrame(
      faces: const [],
      imageSize: const Size(640, 480),
      rotation: FrameRotation.deg90,
      lensDirection: CameraLensDirection.front,
      processingTime: Duration.zero,
      capturedAt: DateTime(2026),
    );
    Rect at(Offset p) => FaceFraming.faceInBox(
      [p],
      frame: frame,
      platform: TargetPlatform.iOS,
      previewQuarterTurns: 1,
    );
    // Turned, the picture is 480×640: scaled to 4 units wide it's 5.33 tall,
    // so in the 3-unit-tall box 1.17 units are cropped top and bottom.
    final topLeft = at(Offset.zero);
    expect(topLeft.left, closeTo(4, 1e-9));
    expect(topLeft.top, closeTo(-7 / 6, 1e-9));
    // The image centre stays the box centre.
    expect(at(const Offset(320, 240)).center.dx, closeTo(2, 1e-9));
    expect(at(const Offset(320, 240)).center.dy, closeTo(1.5, 1e-9));
  });
}
