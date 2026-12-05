import 'package:camera/camera.dart' show CameraLensDirection;
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

const Map<DeviceOrientation, int> _deviceOrientationDegrees = {
  DeviceOrientation.portraitUp: 0,
  DeviceOrientation.landscapeLeft: 90,
  DeviceOrientation.portraitDown: 180,
  DeviceOrientation.landscapeRight: 270,
};

/// Works out how a camera image must be rotated so the face is upright.
///
/// Camera sensors are mounted at an angle ([sensorOrientation]) that differs
/// between devices, and the user can hold the tablet in any direction. Face
/// engines need the combined rotation, otherwise they find no faces at all.
///
/// - **iOS** reports frames already compensated for the device orientation,
///   so only the sensor angle matters.
/// - **Android** needs the device orientation added (front camera) or
///   subtracted (back camera).
///
/// Returns `null` when the rotation can't be determined (unsupported platform).
/// Logic follows the official google_ml_kit_flutter example (MIT).
FrameRotation? imageRotation({
  required TargetPlatform platform,
  required int sensorOrientation,
  required CameraLensDirection lensDirection,
  required DeviceOrientation deviceOrientation,
}) {
  switch (platform) {
    case TargetPlatform.iOS:
      return FrameRotation.fromDegrees(sensorOrientation);
    case TargetPlatform.android:
      final deviceDegrees = _deviceOrientationDegrees[deviceOrientation];
      if (deviceDegrees == null) return null;
      final degrees = lensDirection == CameraLensDirection.front
          ? (sensorOrientation + deviceDegrees) % 360
          : (sensorOrientation - deviceDegrees + 360) % 360;
      return FrameRotation.fromDegrees(degrees);
    case TargetPlatform.fuchsia:
    case TargetPlatform.linux:
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
      return null;
  }
}
