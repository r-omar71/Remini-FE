import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fixtures.dart';

void main() {
  group('FaceTrackingFrame.primaryFace', () {
    test('is null when no face is in view', () {
      expect(fakeFrame(faces: []).primaryFace, isNull);
    });

    test('is the largest face', () {
      final small = fakeFace(box: const Rect.fromLTWH(0, 0, 50, 50));
      final large = fakeFace(box: const Rect.fromLTWH(0, 0, 200, 200));

      expect(fakeFrame(faces: [small, large]).primaryFace, same(large));
    });
  });
}
