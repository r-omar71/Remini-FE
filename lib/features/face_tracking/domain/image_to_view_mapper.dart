import 'dart:ui' show Offset, Rect, Size;

import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

/// Converts positions from the face engine (camera image pixels) to positions on the
/// screen widget that shows the camera preview.
///
/// Three things have to be handled:
/// 1. **Scale**: the image is e.g. 640×480 but the preview widget is a
///    different size.
/// 2. **Rotation**: on Android a sideways image reports positions in the
///    rotated frame, so width and height swap.
/// 3. **Mirroring**: the front camera preview is shown mirrored (like a
///    mirror), so x is flipped.
///
/// Pure Dart with no device needed, so it's fully unit tested.
/// Logic follows the official google_ml_kit_flutter example (MIT).
class ImageToViewMapper {
  const ImageToViewMapper({
    required this.imageSize,
    required this.viewSize,
    required this.rotation,
    required this.lensDirection,
    required this.platform,
  });

  final Size imageSize;
  final Size viewSize;
  final FrameRotation rotation;
  final CameraLensDirection lensDirection;
  final TargetPlatform platform;

  bool get _swapAxes => rotation.isSideways && platform != TargetPlatform.iOS;

  double get _sourceWidth => _swapAxes ? imageSize.height : imageSize.width;

  double get _sourceHeight => _swapAxes ? imageSize.width : imageSize.height;

  double mapX(double x) {
    final scaled = x * viewSize.width / _sourceWidth;
    return switch (rotation) {
      FrameRotation.deg90 => scaled,
      FrameRotation.deg270 => viewSize.width - scaled,
      FrameRotation.deg0 || FrameRotation.deg180 =>
        lensDirection == CameraLensDirection.back
            ? scaled
            : viewSize.width - scaled,
    };
  }

  double mapY(double y) => y * viewSize.height / _sourceHeight;

  Offset mapOffset(double x, double y) => Offset(mapX(x), mapY(y));

  Offset mapPoint(Offset point) => mapOffset(point.dx, point.dy);

  /// Maps a box. Mirroring can swap left and right, so the result is
  /// normalised to always have a positive width and height.
  Rect mapRect(Rect rect) => Rect.fromPoints(
    mapOffset(rect.left, rect.top),
    mapOffset(rect.right, rect.bottom),
  );
}
