import 'dart:async';
import 'dart:math';

import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/repository/camera_service.dart';

/// Pretend camera for Sprint 1, until the real one is connected.
///
/// After [start], a face is found after one [checkStep] and is in the oval
/// after the next, and while it runs a reaction is "read" every
/// [reactionEvery] (mostly positive or neutral, sometimes unknown, like the
/// smile rule).
class FakeCameraService implements CameraService {
  FakeCameraService({
    this.checkStep = const Duration(milliseconds: 900),
    this.reactionEvery = const Duration(seconds: 6),
    Random? random,
  }) : _random = random ?? Random(7);

  /// Time from starting to finding the face, and from there to the face
  /// sitting in the oval.
  final Duration checkStep;
  final Duration reactionEvery;
  final Random _random;

  final _readings = StreamController<CameraReading>.broadcast();
  final _reactions = StreamController<ReactionLabel>.broadcast();
  Timer? _checkTimer;
  Timer? _reactionTimer;
  var _passed = 0;
  final _users = <Object>{};

  @override
  String get modelVersion => 'fake-v1';

  @override
  Stream<CameraReading> get readings => _readings.stream;

  @override
  Stream<ReactionLabel> get reactions => _reactions.stream;

  @override
  Future<void> start(Object user) async {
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
      _reactions.add(switch (roll) {
        < 6 => ReactionLabel.positive,
        < 9 => ReactionLabel.neutral,
        _ => ReactionLabel.unknown,
      });
    });
  }

  @override
  Future<void> stop(Object user) async {
    _users.remove(user);
    if (_users.isNotEmpty) return;
    _checkTimer?.cancel();
    _reactionTimer?.cancel();
    _checkTimer = null;
    _reactionTimer = null;
  }

  void _emitReading() => _readings.add(
    CameraReading(faceDetected: _passed > 0, faceInPosition: _passed > 1),
  );
}
