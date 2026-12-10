import 'dart:async';

import 'package:camera/camera.dart' show CameraController, CameraPreview;
import 'package:flutter/foundation.dart'
    show
        TargetPlatform,
        ValueListenable,
        ValueNotifier,
        debugPrint,
        defaultTargetPlatform,
        kDebugMode;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/face_tracking/data/face_tracker.dart';
import 'package:remini/features/face_tracking/domain/face_tracking_frame.dart';
import 'package:remini/features/face_tracking/domain/preview_rotation.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/models/live_smile.dart';
import 'package:remini/features/session/models/smile_rule.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/face_framing.dart';
import 'package:remini/features/session/widgets/face_mesh_painter.dart';

/// The real camera: the face tracking module's [FaceTracker] (MediaPipe Face
/// Landmarker) behind the app's [CameraService].
///
/// - Several screens can hold the camera at once (the camera check hands
///   over to the session); the tracker runs while anyone holds it.
/// - Each frame becomes a [CameraReading] with [FaceFraming], published only
///   when it has changed and stayed the same for [settleFrames] frames, so
///   the oval and Start session don't flicker at the edge of the oval.
/// - Reactions: the smile rule ([SmileRule], ARP-84) reads the largest
///   face's smile values and head pose on every frame and adds one label to
///   [reactions] every [SmileRuleConfig.readingInterval] while the camera
///   is on. Only the label leaves this class.
///
/// Camera frames are analysed on the tablet and dropped; nothing is stored
/// or sent (NFR-4).
class FaceTrackingCameraService implements CameraService {
  FaceTrackingCameraService({
    required this._tracker,
    TargetPlatform? platform,
    this.settleFrames = 3,
    SmileRuleConfig smileRule = SmileRuleConfig.standard,
  }) : _platform = platform ?? defaultTargetPlatform,
       _smileRule = SmileRule(config: smileRule);

  final FaceTracker _tracker;
  final TargetPlatform _platform;

  /// How many frames in a row a new reading must hold before it's published.
  final int settleFrames;

  /// Turns frames into reaction labels.
  final SmileRule _smileRule;

  final _users = <Object>{};
  final _readings = StreamController<CameraReading>.broadcast();
  final _reactions = StreamController<ReactionLabel>.broadcast();

  /// Tracker starts and stops run one after another, in this queue.
  Future<void> _queue = Future<void>.value();
  bool _running = false;
  StreamSubscription<FaceTrackingFrame>? _frames;

  CameraReading _published = const CameraReading.none();
  CameraReading? _candidate;
  var _candidateFrames = 0;

  /// How the preview has to be laid out, from the latest frame.
  final _layout = ValueNotifier<_PreviewLayout?>(null);

  /// The latest frame, for drawing the face mesh on the preview. Updated on
  /// every frame (not settled like [readings]), so the mesh follows the face.
  final _meshFrame = ValueNotifier<FaceMeshFrame?>(null);

  final _liveSmile = ValueNotifier<LiveSmile?>(null);

  @override
  String get modelVersion => smileModelVersion;

  /// Version tag of the Sprint 1 smile rule, as in the API contract.
  static const String smileModelVersion = 'smile-v1';

  @override
  Stream<CameraReading> get readings => _readings.stream;

  @override
  Stream<ReactionLabel> get reactions => _reactions.stream;

  @override
  ValueListenable<LiveSmile?> get liveSmile => _liveSmile;

  @override
  Future<void> start(Object user) async {
    // Recorded before any await, so a stop from another user meanwhile
    // doesn't turn the camera off (see CameraService.start).
    _users.add(user);
    try {
      await _sync();
    } on Object {
      _users.remove(user);
      rethrow;
    }
  }

  @override
  Future<void> stop(Object user) async {
    _users.remove(user);
    await _sync();
  }

  /// Starts or stops the tracker to match whether anyone holds the camera.
  /// Each step reads [_users] when it runs, so the last change wins. A
  /// failure is thrown to the caller of that step only.
  Future<void> _sync() {
    final step = _queue.then((_) async {
      final want = _users.isNotEmpty;
      if (want == _running) return;
      if (want) {
        _resetReadings();
        _frames = _tracker.frames.listen(_onFrame, onError: _onFrameError);
        try {
          await _tracker.start();
          _running = true;
          _layout.value = _layoutFor(null);
        } on Object catch (error) {
          await _frames?.cancel();
          _frames = null;
          throw error is FaceTrackerException
              ? CameraServiceException(_failureOf(error), error.details)
              : CameraServiceException(CameraFailure.unknown, '$error');
        }
      } else {
        _running = false;
        await _frames?.cancel();
        _frames = null;
        // A half-finished reading is dropped, like the pretend camera's.
        _smileRule.reset();
        await _tracker.stop();
        _layout.value = null;
        _meshFrame.value = null;
        _liveSmile.value = null;
      }
    });
    // Later steps run even if this one failed.
    _queue = step.catchError((Object _) {});
    return step;
  }

  void _onFrame(FaceTrackingFrame frame) {
    final turns = _quarterTurns(frame);
    final layout = _layoutFor(turns);
    if (layout != _layout.value) _layout.value = layout;
    _meshFrame.value = (frame: frame, previewQuarterTurns: turns);
    _readReaction(frame);

    final reading = FaceFraming.readingFor(
      frame,
      platform: _platform,
      previewQuarterTurns: turns,
    );
    if (reading == _published) {
      _candidate = null;
      return;
    }
    if (reading != _candidate) {
      _candidate = reading;
      _candidateFrames = 0;
    }
    _candidateFrames++;
    if (_candidateFrames >= settleFrames) {
      _published = reading;
      _candidate = null;
      if (!_readings.isClosed) _readings.add(reading);
    }
  }

  /// Feeds the frame to the smile rule and passes on any label it makes.
  /// The frame itself is not kept.
  void _readReaction(FaceTrackingFrame frame) {
    final face = frame.isHeld ? null : frame.primaryFace;
    final label = _smileRule.add(
      frame.capturedAt,
      face == null
          ? null
          : SmileInput.fromExpressions(
              face.expressions,
              yaw: face.headPose?.yaw,
              pitch: face.headPose?.pitch,
            ),
    );
    _liveSmile.value = LiveSmile(
      score: _smileRule.smoothedScore,
      readability: _smileRule.lastReadability ?? FaceReadability.noFace,
      isSmiling: _smileRule.isSmiling,
      smileOn: _smileRule.config.smileOn,
      smileOff: _smileRule.config.smileOff,
    );
    if (label == null || _reactions.isClosed) return;
    if (kDebugMode) {
      // For tuning SmileRuleConfig on the tablet; debug builds only, and
      // only to the local console.
      debugPrint(
        'Remini smile: ${label.code} '
        '(smoothed score ${_smileRule.smoothedScore?.toStringAsFixed(2)})',
      );
    }
    _reactions.add(label);
  }

  void _onFrameError(Object error, StackTrace stackTrace) {
    // Other errors affect one frame only.
    if (error is! FaceTrackerException) return;
    // The tracker stopped by itself: start() must be called again.
    _running = false;
    unawaited(_frames?.cancel());
    _frames = null;
    _smileRule.reset();
    _layout.value = null;
    _meshFrame.value = null;
    _liveSmile.value = null;
    _readings.addError(
      CameraServiceException(_failureOf(error), error.details),
      stackTrace,
    );
  }

  void _resetReadings() {
    _published = const CameraReading.none();
    _candidate = null;
    _candidateFrames = 0;
    _smileRule.reset();
  }

  int _quarterTurns(FaceTrackingFrame frame) => previewQuarterTurns(
    platform: _platform,
    imageSize: frame.imageSize,
    deviceOrientation:
        _tracker.cameraController?.value.deviceOrientation ??
        DeviceOrientation.landscapeLeft,
    rotation: frame.rotation,
  );

  _PreviewLayout? _layoutFor(int? quarterTurns) {
    final controller = _tracker.cameraController;
    if (controller == null || !controller.value.isInitialized) return null;
    return _PreviewLayout(controller, quarterTurns ?? 0);
  }

  static CameraFailure _failureOf(FaceTrackerException e) =>
      switch (e.failure) {
        FaceTrackerFailure.permissionDenied => CameraFailure.permissionDenied,
        FaceTrackerFailure.noCamera => CameraFailure.noCamera,
        FaceTrackerFailure.unknown => CameraFailure.unknown,
      };

  @override
  Widget buildPreview(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _FaceTrackingPreview(_layout),
      RepaintBoundary(
        child: CustomPaint(
          painter: FaceMeshPainter(frames: _meshFrame, platform: _platform),
        ),
      ),
    ],
  );

  /// Releases the camera and the face engine for good.
  Future<void> dispose() async {
    _users.clear();
    await _sync();
    await _tracker.dispose();
    _layout.dispose();
    _meshFrame.dispose();
    _liveSmile.dispose();
    await _readings.close();
    await _reactions.close();
  }
}

class _PreviewLayout {
  const _PreviewLayout(this.controller, this.quarterTurns);

  final CameraController controller;
  final int quarterTurns;

  @override
  bool operator ==(Object other) =>
      other is _PreviewLayout &&
      identical(other.controller, controller) &&
      other.quarterTurns == quarterTurns;

  @override
  int get hashCode => Object.hash(identityHashCode(controller), quarterTurns);
}

/// The live camera picture, filling its box (cropped at the edges if its
/// shape differs). Laid out the same way [FaceFraming] assumes.
class _FaceTrackingPreview extends StatelessWidget {
  const _FaceTrackingPreview(this.layout);

  final ValueListenable<_PreviewLayout?> layout;

  static const _placeholder = ColoredBox(color: Color(0xFF2A2236));

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: layout,
      builder: (context, layout, _) {
        if (layout == null) return _placeholder;
        final controller = layout.controller;
        final value = controller.value;
        if (!value.isInitialized || value.previewSize == null) {
          return _placeholder;
        }
        // previewSize is the camera's own (landscape) size, e.g. 640×480.
        final preview = value.previewSize!;
        final landscape =
            value.deviceOrientation == DeviceOrientation.landscapeLeft ||
            value.deviceOrientation == DeviceOrientation.landscapeRight;
        final turns = layout.quarterTurns;
        final Size shown;
        final Widget picture;
        if (turns == 0) {
          // CameraPreview turns the picture to match the screen itself.
          shown = landscape ? preview : Size(preview.height, preview.width);
          picture = CameraPreview(controller);
        } else {
          // Frames arrive sideways on some iOS devices (previewQuarterTurns).
          // The raw picture has the camera's own shape until it's turned,
          // as on the face debug screen.
          shown = turns.isOdd ? Size(preview.height, preview.width) : preview;
          picture = RotatedBox(
            quarterTurns: turns,
            child: controller.buildPreview(),
          );
        }
        return ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox.fromSize(size: shown, child: picture),
          ),
        );
      },
    );
  }
}
