import 'package:camera/camera.dart' show CameraController;
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';

/// Why the tracker could not start or had to stop.
enum FaceTrackerFailure { permissionDenied, noCamera, unknown }

class FaceTrackerException implements Exception {
  const FaceTrackerException(this.failure, [this.details]);

  final FaceTrackerFailure failure;
  final String? details;

  @override
  String toString() =>
      'FaceTrackerException(${failure.name}'
      '${details == null ? '' : ': $details'})';
}

/// Opens the camera and reports the faces it sees, frame by frame.
///
/// This is the module's main entry point. Screens and cubits depend on this
/// interface, not on the camera or a face engine directly, so they can be
/// tested with a fake tracker and no device, and the engine can be swapped.
///
/// Implementations: `MediaPipeFaceTracker` (main) and `MlKitFaceTracker`.
abstract interface class FaceTracker {
  /// Short name of the face engine, for display (e.g. "MediaPipe").
  String get engineName;

  /// Analysed frames. A [FaceTrackerException] delivered as a stream error
  /// means tracking stopped and [start] must be called again; other errors
  /// affect one frame only.
  Stream<FaceTrackingFrame> get frames;

  /// The running camera, for showing a preview. `null` until [start] finishes.
  CameraController? get cameraController;

  /// Opens the camera and starts analysing. Throws [FaceTrackerException].
  Future<void> start();

  /// Stops the camera (e.g. when the app goes to the background).
  /// [start] can be called again afterwards.
  Future<void> stop();

  /// Releases the camera and the face engine for good.
  Future<void> dispose();
}
