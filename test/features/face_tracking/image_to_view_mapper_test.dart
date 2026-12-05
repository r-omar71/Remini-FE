import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';
import 'package:remini/features/face_tracking/domain/image_to_view_mapper.dart';

void main() {
  ImageToViewMapper mapper({
    Size image = const Size(640, 480),
    Size view = const Size(320, 240),
    FrameRotation rotation = FrameRotation.deg0,
    CameraLensDirection lens = CameraLensDirection.back,
    TargetPlatform platform = TargetPlatform.android,
  }) {
    return ImageToViewMapper(
      imageSize: image,
      viewSize: view,
      rotation: rotation,
      lensDirection: lens,
      platform: platform,
    );
  }

  group('ImageToViewMapper', () {
    test('scales image pixels to the view size (back camera, upright)', () {
      final m = mapper();

      expect(m.mapOffset(100, 100), const Offset(50, 50));
    });

    test('mirrors x for the front camera', () {
      final m = mapper(lens: CameraLensDirection.front);

      expect(m.mapX(100), 270);
    });

    test('swaps width and height on Android when the image is sideways', () {
      final m = mapper(
        view: const Size(480, 640),
        rotation: FrameRotation.deg270,
        lens: CameraLensDirection.front,
      );

      // Source is treated as 480 wide x 640 tall, then flipped on x.
      expect(m.mapX(100), 380);
      expect(m.mapY(200), 200);
    });

    test('does not swap axes on iOS', () {
      final m = mapper(
        rotation: FrameRotation.deg90,
        platform: TargetPlatform.iOS,
      );

      expect(m.mapOffset(100, 100), const Offset(50, 50));
    });

    test('mapRect keeps a positive width after mirroring', () {
      final m = mapper(
        view: const Size(640, 480),
        lens: CameraLensDirection.front,
      );

      final rect = m.mapRect(const Rect.fromLTWH(100, 100, 200, 100));

      expect(rect, const Rect.fromLTRB(340, 100, 540, 200));
      expect(rect.width, 200);
    });
  });
}
