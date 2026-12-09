import 'dart:async';
import 'dart:collection' show SplayTreeMap;
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:remini/features/face_tracking/data/camera_source.dart';
import 'package:remini/features/face_tracking/data/face_tracker.dart';
import 'package:remini/features/face_tracking/data/mediapipe_face_adapter.dart';
import 'package:remini/features/face_tracking/data/yuv_to_rgb.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';
import 'package:remini/features/face_tracking/domain/image_rotation.dart';

/// [FaceTracker] backed by Google's MediaPipe Face Landmarker, through the
/// official `mediapipe_vision` package (docs/decisions/0003).
///
/// Per face: 478 points (including both irises), 52 expression values
/// ("blendshapes", e.g. `browInnerUp`, `mouthPressLeft`) and the head's 3D
/// pose.
///
/// How a frame flows:
/// 1. The camera delivers a frame (BGRA on iOS, YUV on Android).
/// 2. It's handed to MediaPipe in live-stream mode, with the rotation that
///    makes the face upright. MediaPipe runs one frame at a time and keeps
///    only the newest waiting one, so it never falls behind the camera.
///    Android's YUV is converted to RGB only for frames that actually run.
/// 3. MediaPipe tracks the face from frame to frame (instead of finding it
///    from scratch) and smooths it, which is what makes it steady.
/// 4. Results come back on a stream and are turned into [FaceTrackingFrame]s.
///
/// Everything runs on the device; frames are analysed in memory and dropped
/// (docs/decisions/0002).
class MediaPipeFaceTracker implements FaceTracker {
  MediaPipeFaceTracker({
    TargetPlatform? platform,
    CameraSource? camera,
    this.delegate = Delegate.cpu,
  }) : _platform = platform ?? defaultTargetPlatform,
       _camera =
           camera ??
           CameraSource(
             imageFormat:
                 (platform ?? defaultTargetPlatform) == TargetPlatform.android
                 ? ImageFormatGroup.yuv420
                 : ImageFormatGroup.bgra8888,
           );

  /// CPU by default: the same numbers MediaPipe gives in Python on a
  /// computer, which matters when the emotion model is trained there. GPU
  /// is faster but its output can differ slightly, and Google hasn't tested
  /// it on iPads.
  final Delegate delegate;

  final TargetPlatform _platform;
  final CameraSource _camera;
  final StreamController<FaceTrackingFrame> _frames =
      StreamController<FaceTrackingFrame>.broadcast();

  /// MediaPipe needs strictly increasing timestamps for the task's lifetime.
  final Stopwatch _clock = Stopwatch()..start();
  int _lastTimestamp = -1;

  /// What we need to build a [FaceTrackingFrame] when a frame's result comes
  /// back, by timestamp. Frames MediaPipe drops are cleared as later results
  /// arrive.
  final SplayTreeMap<int, _PendingFrame> _pending = SplayTreeMap();

  FaceLandmarker? _task;
  StreamSubscription<FaceLandmarkerResult>? _results;
  Uint8List? _rgbBuffer;
  bool _disposed = false;

  @override
  String get engineName => 'MediaPipe';

  @override
  Stream<FaceTrackingFrame> get frames => _frames.stream;

  @override
  CameraController? get cameraController => _camera.controller;

  @override
  Future<void> start() async {
    if (_disposed) throw StateError('FaceTracker was used after dispose().');
    if (_task == null) {
      final FaceLandmarker task;
      try {
        task = await FaceLandmarker.create(
          FaceLandmarkerOptions(
            model: VisionModels.faceLandmarker,
            runningMode: RunningMode.liveStream,
            delegate: delegate,
            // MediaPipe's own frame-to-frame smoothing only runs with 1.
            numFaces: 1,
            outputFaceBlendshapes: true,
            outputFacialTransformationMatrixes: true,
          ),
        );
      } on MediaPipeException catch (e) {
        throw FaceTrackerException(
          FaceTrackerFailure.unknown,
          'MediaPipe could not start: $e',
        );
      }
      if (_disposed) {
        await task.dispose();
        return;
      }
      _task = task;
      // MediaPipe requires a listener before the first frame.
      _results = task.results.listen(_onResult, onError: _onTaskError);
    }
    await _camera.start(_onImage);
  }

  void _onImage(
    CameraImage image,
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    final task = _task;
    if (task == null || _disposed) return;

    final rotation = imageRotation(
      platform: _platform,
      sensorOrientation: camera.sensorOrientation,
      lensDirection: camera.lensDirection,
      deviceOrientation: deviceOrientation,
    );
    if (rotation == null) return;
    // A frame MediaPipe can't read ends its task, so skip odd ones here.
    if (!_isReadable(image)) return;

    final now = _clock.elapsedMilliseconds;
    final timestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;
    _lastTimestamp = timestamp;
    _pending[timestamp] = _PendingFrame(
      imageSize: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      lensDirection: camera.lensDirection,
      capturedAt: DateTime.now(),
    );

    try {
      task.detectAsync(
        // Built only if MediaPipe runs this frame rather than dropping it.
        VisionImage.deferred(() => _toVisionImage(image)),
        timestampMilliseconds: timestamp,
        rotationDegrees: rotation.degrees,
      );
    } on Object catch (error, stackTrace) {
      _pending.remove(timestamp);
      if (!_frames.isClosed) _frames.addError(error, stackTrace);
    }
  }

  bool _isReadable(CameraImage image) {
    if (image.width <= 0 || image.height <= 0) return false;
    final planes = image.planes;
    if (_platform == TargetPlatform.android) {
      if (planes.length != 3) return false;
      final y = planes[0];
      final lastLuma = (image.height - 1) * y.bytesPerRow + image.width;
      return y.bytes.length >= lastLuma;
    }
    if (planes.isEmpty) return false;
    final plane = planes.first;
    return plane.bytesPerRow >= image.width * 4 &&
        plane.bytes.length >= plane.bytesPerRow * image.height;
  }

  VisionImage _toVisionImage(CameraImage image) {
    if (_platform == TargetPlatform.android) {
      final [y, u, v] = image.planes;
      YuvPlane plane(Plane p) => (
        bytes: p.bytes,
        bytesPerRow: p.bytesPerRow,
        bytesPerPixel: p.bytesPerPixel ?? 1,
      );
      final rgb = yuv420ToRgb(
        width: image.width,
        height: image.height,
        y: plane(y),
        u: plane(u),
        v: plane(v),
        into: _rgbBuffer,
      );
      _rgbBuffer = rgb;
      return VisionImage.fromPixels(
        pixels: rgb,
        width: image.width,
        height: image.height,
        format: VisionPixelFormat.rgb,
      );
    }
    final plane = image.planes.first;
    // MediaPipe wants exactly height × bytesPerRow bytes; drop any extra.
    final size = plane.bytesPerRow * image.height;
    return VisionImage.fromPixels(
      pixels: plane.bytes.length == size
          ? plane.bytes
          : Uint8List.sublistView(plane.bytes, 0, size),
      width: image.width,
      height: image.height,
      format: VisionPixelFormat.bgra,
      bytesPerRow: plane.bytesPerRow,
    );
  }

  void _onResult(FaceLandmarkerResult result) {
    final timestamp = result.timestampMilliseconds;
    if (timestamp == null) return;
    // Forget this frame and any older ones MediaPipe dropped.
    final pending = _pending.remove(timestamp);
    _pending.removeWhere((t, _) => t < timestamp);
    if (pending == null || _frames.isClosed) return;

    _frames.add(
      FaceTrackingFrame(
        faces: MediaPipeFaceAdapter.toObservations(
          result,
          imageSize: pending.imageSize,
          rotation: pending.rotation,
          platform: _platform,
        ),
        imageSize: pending.imageSize,
        rotation: pending.rotation,
        lensDirection: pending.lensDirection,
        // From camera frame to result, including waiting for MediaPipe.
        processingTime: DateTime.now().difference(pending.capturedAt),
        capturedAt: pending.capturedAt,
      ),
    );
  }

  /// A failure inside MediaPipe ends its task for good. Release everything
  /// and report it as a [FaceTrackerException], so the screen offers a retry,
  /// and [start] builds a fresh task.
  Future<void> _onTaskError(Object error, StackTrace stackTrace) async {
    final task = _task;
    _task = null;
    _pending.clear();
    await _results?.cancel();
    _results = null;
    await _camera.stop();
    await task?.dispose();
    if (!_frames.isClosed) {
      _frames.addError(
        FaceTrackerException(
          FaceTrackerFailure.unknown,
          'MediaPipe stopped: $error',
        ),
        stackTrace,
      );
    }
  }

  @override
  Future<void> stop() async {
    await _camera.stop();
    _pending.clear();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _camera.stop();
    final task = _task;
    _task = null;
    // Delivers the frames still in flight, then closes the results stream.
    await task?.dispose();
    await _results?.cancel();
    await _frames.close();
  }
}

class _PendingFrame {
  const _PendingFrame({
    required this.imageSize,
    required this.rotation,
    required this.lensDirection,
    required this.capturedAt,
  });

  final Size imageSize;
  final FrameRotation rotation;
  final CameraLensDirection lensDirection;
  final DateTime capturedAt;
}
