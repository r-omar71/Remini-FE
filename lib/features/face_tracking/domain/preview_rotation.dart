import 'dart:ui' show Size;

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

/// How many clockwise quarter turns the camera preview needs to look upright.
///
/// On iOS the camera plugin is meant to deliver frames already turned to
/// match the screen, but on some iPhones (seen on an iPhone 18 Pro Max,
/// camera_avfoundation 0.11.1) the frames stay in the sensor's sideways
/// orientation: a 640×480 image while the phone is held upright. Shown as-is
/// the preview is turned 90° and stretched. When that happens this returns the
/// turns that the face engine's [rotation] already uses to read the frame upright.
///
/// Returns 0 when the frame already matches the screen, and always on Android,
/// where the plugin's `CameraPreview` handles rotation itself.
int previewQuarterTurns({
  required TargetPlatform platform,
  required Size imageSize,
  required DeviceOrientation deviceOrientation,
  required FrameRotation rotation,
}) {
  if (platform != TargetPlatform.iOS) return 0;
  final imageIsLandscape = imageSize.width > imageSize.height;
  final screenIsLandscape =
      deviceOrientation == DeviceOrientation.landscapeLeft ||
      deviceOrientation == DeviceOrientation.landscapeRight;
  if (imageIsLandscape == screenIsLandscape) return 0;
  return rotation.quarterTurns;
}
