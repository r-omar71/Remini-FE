import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:remini/features/face_tracking/data/face_tracker.dart';

/// Called for every camera frame, with the camera it came from and how the
/// device was held at the time.
typedef CameraFrameCallback = void Function(
  CameraImage image,
  CameraDescription camera,
  DeviceOrientation deviceOrientation,
);

/// Opens a camera and streams its frames. Shared by every face engine, so
/// they all see the same frames and handle the camera the same way.
class CameraSource {
  CameraSource({
    required this.imageFormat,
    this.lensDirection = CameraLensDirection.front,
    this.resolution = ResolutionPreset.medium,
  });

  /// Pixel format to ask the camera for (each engine reads a different one).
  final ImageFormatGroup imageFormat;

  final CameraLensDirection lensDirection;

  /// `medium` is about 640×480: enough for a face at tablet distance, and
  /// small enough to copy to the engine 30 times a second.
  final ResolutionPreset resolution;

  CameraController? _controller;

  /// The running camera, for showing a preview. `null` while stopped.
  CameraController? get controller => _controller;

  /// Opens the camera and starts calling [onFrame]. Does nothing if it's
  /// already running. Throws [FaceTrackerException].
  Future<void> start(CameraFrameCallback onFrame) async {
    if (_controller != null) return;

    final List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      throw _toTrackerException(e);
    }
    if (cameras.isEmpty) {
      throw const FaceTrackerException(FaceTrackerFailure.noCamera);
    }

    final camera = cameras.firstWhere(
      (c) => c.lensDirection == lensDirection,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      camera,
      resolution,
      enableAudio: false,
      imageFormatGroup: imageFormat,
    );

    try {
      await controller.initialize();
      await controller.startImageStream(
        (image) => onFrame(image, camera, controller.value.deviceOrientation),
      );
    } on CameraException catch (e) {
      await controller.dispose();
      throw _toTrackerException(e);
    }
    _controller = controller;
  }

  /// Releases the camera. [start] can be called again afterwards.
  Future<void> stop() async {
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    if (controller.value.isStreamingImages) {
      await controller.stopImageStream();
    }
    await controller.dispose();
  }

  static FaceTrackerException _toTrackerException(CameraException e) {
    return switch (e.code) {
      'CameraAccessDenied' ||
      'CameraAccessDeniedWithoutPrompt' ||
      'CameraAccessRestricted' => FaceTrackerException(
        FaceTrackerFailure.permissionDenied,
        e.description,
      ),
      _ => FaceTrackerException(
        FaceTrackerFailure.unknown,
        '${e.code}: ${e.description}',
      ),
    };
  }
}
