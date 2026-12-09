import 'dart:async';

import 'package:camera/camera.dart' show CameraController;
import 'package:remini/features/face_tracking/data/face_tracker.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';

/// A [FaceTracker] with no camera, for tests. Push frames with [emit].
class FakeFaceTracker implements FaceTracker {
  FakeFaceTracker({this.startError});

  /// When set, [start] throws it (e.g. permission denied).
  FaceTrackerException? startError;

  final StreamController<FaceTrackingFrame> _frames =
      StreamController<FaceTrackingFrame>.broadcast();

  int startCalls = 0;
  int stopCalls = 0;
  bool disposed = false;

  void emit(FaceTrackingFrame frame) => _frames.add(frame);

  void emitError(Object error) => _frames.addError(error);

  @override
  String get engineName => 'Fake';

  @override
  Stream<FaceTrackingFrame> get frames => _frames.stream;

  @override
  CameraController? get cameraController => null;

  @override
  Future<void> start() async {
    startCalls++;
    final error = startError;
    if (error != null) throw error;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _frames.close();
  }
}
