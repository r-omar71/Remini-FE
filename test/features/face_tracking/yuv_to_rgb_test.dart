import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/face_tracking/data/yuv_to_rgb.dart';

void main() {
  group('yuv420ToRgb', () {
    YuvPlane plane(List<int> bytes, int bytesPerRow, [int pixel = 1]) => (
      bytes: Uint8List.fromList(bytes),
      bytesPerRow: bytesPerRow,
      bytesPerPixel: pixel,
    );

    test('neutral chroma gives grey', () {
      final rgb = yuv420ToRgb(
        width: 2,
        height: 2,
        y: plane([100, 100, 100, 100], 2),
        u: plane([128], 1),
        v: plane([128], 1),
      );

      expect(rgb, everyElement(100));
      expect(rgb, hasLength(12));
    });

    test('reads red from strong V, with row padding and pixel stride 2', () {
      final rgb = yuv420ToRgb(
        width: 2,
        height: 1,
        // 2 pixels plus 2 bytes of row padding.
        y: plane([81, 81, 0, 0], 4),
        // Interleaved chroma: every second byte.
        u: plane([90, 0], 2, 2),
        v: plane([240, 0], 2, 2),
      );

      expect(rgb[0], greaterThan(200)); // red
      expect(rgb[1], lessThan(60)); // green
      expect(rgb[2], lessThan(60)); // blue
    });
  });
}
