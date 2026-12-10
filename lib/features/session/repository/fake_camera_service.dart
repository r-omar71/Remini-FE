import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/models/live_smile.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/widgets/face_guide_painter.dart';

/// Pretend camera for Sprint 1, until the real one is connected.
///
/// After [start], a face is found after one [checkStep] and is in the oval
/// after the next, and while it runs a reaction is "read" every
/// [reactionEvery] (mostly positive or neutral, sometimes unknown, like the
/// smile rule). The live smile meter drifts toward a score that matches the
/// label being "read", so the analytics view looks believable in demos.
class FakeCameraService implements CameraService {
  FakeCameraService({
    this.checkStep = const Duration(milliseconds: 900),
    this.reactionEvery = const Duration(seconds: 6),
    this.failOnStart,
    Random? random,
  }) : _random = random ?? Random(7);

  /// Time from starting to finding the face, and from there to the face
  /// sitting in the oval.
  final Duration checkStep;
  final Duration reactionEvery;

  /// When set, [start] throws this failure, like a real camera whose
  /// permission was denied. Can be changed between calls to test a retry.
  CameraFailure? failOnStart;

  final Random _random;

  final _readings = StreamController<CameraReading>.broadcast();
  final _reactions = StreamController<ReactionLabel>.broadcast();
  Timer? _checkTimer;
  Timer? _reactionTimer;
  Timer? _meterTimer;
  final _liveSmile = ValueNotifier<LiveSmile?>(null);

  /// Where the pretend smile score is heading; `null` while the pretend
  /// face can't be read.
  double? _target = 0.15;
  var _passed = 0;
  final _users = <Object>{};

  /// Whether the camera is on, for tests.
  bool get isOn => _checkTimer != null;

  @override
  String get modelVersion => 'fake-v1';

  @override
  Stream<CameraReading> get readings => _readings.stream;

  @override
  Stream<ReactionLabel> get reactions => _reactions.stream;

  @override
  ValueListenable<LiveSmile?> get liveSmile => _liveSmile;

  @override
  Future<void> start(Object user) async {
    final failure = failOnStart;
    if (failure != null) throw CameraServiceException(failure, 'fake');
    _users.add(user);
    if (_checkTimer != null) return; // Already on for someone else.
    _passed = 0;
    _emitReading();
    _checkTimer = Timer.periodic(checkStep, (_) {
      if (_passed < 2) _passed++;
      _emitReading();
    });
    _reactionTimer = Timer.periodic(reactionEvery, (_) {
      final roll = _random.nextInt(10);
      final label = switch (roll) {
        < 6 => ReactionLabel.positive,
        < 9 => ReactionLabel.neutral,
        _ => ReactionLabel.unknown,
      };
      _target = switch (label) {
        ReactionLabel.positive => 0.6 + _random.nextDouble() * 0.3,
        ReactionLabel.unknown => null,
        _ => 0.05 + _random.nextDouble() * 0.2,
      };
      _reactions.add(label);
    });
    _target = 0.15;
    _meterTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _stepMeter(),
    );
  }

  void _stepMeter() {
    if (_passed == 0) {
      _liveSmile.value = _meter(null, FaceReadability.noFace);
      return;
    }
    final target = _target;
    final previous = _liveSmile.value?.score;
    if (target == null) {
      _liveSmile.value = _meter(previous, FaceReadability.headTurned);
      return;
    }
    final from = previous ?? target;
    final jitter = (_random.nextDouble() - 0.5) * 0.04;
    final score = (from + (target - from) * 0.25 + jitter).clamp(0.0, 1.0);
    _liveSmile.value = _meter(score, FaceReadability.readable);
  }

  LiveSmile _meter(double? score, FaceReadability readability) {
    // The same on/off switch as the smile rule.
    final was = _liveSmile.value?.isSmiling ?? false;
    final smiling = score != null && (was ? score >= 0.3 : score >= 0.5);
    return LiveSmile(
      score: score,
      readability: readability,
      isSmiling: smiling,
      smileOn: 0.5,
      smileOff: 0.3,
    );
  }

  @override
  Future<void> stop(Object user) async {
    _users.remove(user);
    if (_users.isNotEmpty) return;
    _stopTimers();
  }

  void _stopTimers() {
    _checkTimer?.cancel();
    _reactionTimer?.cancel();
    _meterTimer?.cancel();
    _checkTimer = null;
    _reactionTimer = null;
    _meterTimer = null;
    _liveSmile.value = null;
  }

  /// Makes the camera stop by itself, as when the face engine fails.
  void simulateFailure([CameraFailure failure = CameraFailure.unknown]) {
    _users.clear();
    _stopTimers();
    _readings.addError(CameraServiceException(failure, 'fake'));
  }

  /// A dark stand-in for the camera picture, with a drawn face that glides
  /// into the oval once the pretend face is in position.
  @override
  Widget buildPreview(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(0, -0.2),
        radius: 0.9,
        colors: [Color(0xFF4A3F5C), Color(0xFF2A2236)],
      ),
    ),
    child: StreamBuilder<CameraReading>(
      stream: readings,
      builder: (context, snapshot) {
        final reading = snapshot.data ?? const CameraReading.none();
        if (!reading.faceDetected) return const SizedBox.expand();
        final good = reading.faceInPosition;
        return TweenAnimationBuilder<Offset>(
          tween: Tween(end: good ? Offset.zero : const Offset(0.14, 0.1)),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          builder: (context, shift, _) => CustomPaint(
            size: Size.infinite,
            painter: StandInFacePainter(
              tint: FaceGuidePainter.colorFor(inPosition: good),
              faceShift: shift,
            ),
          ),
        );
      },
    ),
  );

  void _emitReading() => _readings.add(
    CameraReading(faceDetected: _passed > 0, faceInPosition: _passed > 1),
  );
}
