import 'dart:math' as math;

import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/live_smile.dart';

/// The numbers behind the smile rule (ARP-84, docs/decisions/0006).
///
/// The defaults are **starting values**, picked from how MediaPipe's smile
/// blendshapes usually behave (0 to 1; a clear smile is above about 0.5, a
/// resting face below about 0.2). They must be tuned on the iPad with real
/// faces, in the lighting of the demo room.
class SmileRuleConfig {
  const SmileRuleConfig({
    this.readingInterval = const Duration(seconds: 2),
    this.smoothing = const Duration(milliseconds: 300),
    this.smileOn = 0.5,
    this.smileOff = 0.3,
    this.minSmileShare = 0.5,
    this.maxYaw = 35,
    this.maxPitch = 30,
  }) : assert(smileOff <= smileOn, 'smileOff must not be above smileOn');

  /// The values the app runs with.
  static const SmileRuleConfig standard = SmileRuleConfig();

  /// How often a reading (one label) is made from the frames in between.
  /// Measured on the frames' own timestamps, so it doesn't depend on the
  /// camera's frame rate. Short enough that a photo shown for a minute gets
  /// about 30 readings to vote with, long enough that one reading sees
  /// dozens of frames.
  final Duration readingInterval;

  /// Time constant of the moving average on the smile score. About this long
  /// after the mouth changes, the average has moved two thirds of the way;
  /// a one-frame twitch barely moves it. Time-based, so 15 or 30 frames a
  /// second smooth the same.
  final Duration smoothing;

  /// The smoothed smile score at or above which the face counts as smiling.
  final double smileOn;

  /// The smoothed smile score below which a smiling face stops counting as
  /// smiling. Lower than [smileOn] (hysteresis), so a score that hovers
  /// around one threshold doesn't flip the label back and forth.
  final double smileOff;

  /// A reading is `positive` when the face smiled for at least this share of
  /// the frames in which it was usable.
  final double minSmileShare;

  /// Head turned further than this to the side (degrees, either way), and
  /// the face isn't usable: the mouth is seen from the side and the smile
  /// values are unreliable.
  final double maxYaw;

  /// Head tipped further than this up or down (degrees, either way), and the
  /// face isn't usable. Generous, because the camera sits above the screen
  /// and patients look down at the photo.
  final double maxPitch;
}

/// What the smile rule needs from one face in one frame. Built from the
/// face tracker's expression values (blendshapes) and head pose; holds no
/// image.
class SmileInput {
  const SmileInput({
    required this.smileLeft,
    required this.smileRight,
    this.yaw,
    this.pitch,
  });

  /// MediaPipe's blendshape names for the two mouth corners pulling up.
  static const String smileLeftKey = 'mouthSmileLeft';
  static const String smileRightKey = 'mouthSmileRight';

  /// From a face's expression values, or `null` when the engine didn't give
  /// the smile values (so the face can't be read).
  static SmileInput? fromExpressions(
    Map<String, double> expressions, {
    double? yaw,
    double? pitch,
  }) {
    final left = expressions[smileLeftKey];
    final right = expressions[smileRightKey];
    if (left == null || right == null) return null;
    return SmileInput(
      smileLeft: left,
      smileRight: right,
      yaw: yaw,
      pitch: pitch,
    );
  }

  /// 0 to 1 each.
  final double smileLeft;
  final double smileRight;

  /// Head angles in degrees, when the engine gives them.
  final double? yaw;
  final double? pitch;

  /// The mean of both corners. Not the smaller one: older patients (after a
  /// stroke, for example) often smile with one side of the mouth more than
  /// the other, and that should still count.
  double get score => (smileLeft + smileRight) / 2;
}

/// The Sprint 1 smile rule: turns a stream of face measurements into one
/// [ReactionLabel] every [SmileRuleConfig.readingInterval].
///
/// Per frame, the smile score (mean of `mouthSmileLeft` and
/// `mouthSmileRight`) is smoothed with a time-based moving average, and a
/// smiling / not smiling state switches with hysteresis
/// ([SmileRuleConfig.smileOn] / [SmileRuleConfig.smileOff]). At the end of
/// each interval the frames in it vote:
///
/// - [ReactionLabel.unknown]: a usable face in no more than half of the
///   frames (no face found, smile values missing, or head turned away).
/// - [ReactionLabel.positive]: otherwise, smiling in at least
///   [SmileRuleConfig.minSmileShare] of the usable frames.
/// - [ReactionLabel.neutral]: otherwise.
///
/// It never gives [ReactionLabel.negative]; that needs the emotion model.
///
/// Pure Dart: no camera, no Flutter, so it's unit tested with made-up
/// numbers.
class SmileRule {
  SmileRule({this.config = SmileRuleConfig.standard});

  final SmileRuleConfig config;

  /// After this many [SmileRuleConfig.smoothing] periods without a usable
  /// face, the average would be over 99 % the new frame anyway, so it and
  /// the smiling state start afresh.
  static const int _forgetAfter = 5;

  DateTime? _windowStart;
  var _usableFrames = 0;
  var _smilingFrames = 0;
  var _unusableFrames = 0;

  DateTime? _lastUsableAt;
  double? _smoothed;
  var _smiling = false;

  /// The smoothed smile score of the latest usable frame, for debugging and
  /// tests. `null` before the first one.
  double? get smoothedScore => _smoothed;

  /// Whether the latest usable frame counted as smiling.
  bool get isSmiling => _smiling;

  /// Whether the latest frame could be read, and if not, why. `null` before
  /// the first frame.
  FaceReadability? get lastReadability => _lastReadability;
  FaceReadability? _lastReadability;

  /// Takes one frame, captured at [at]. [face] is `null` when no face was
  /// found. Returns a label when this frame closes a reading interval (the
  /// label covers the frames before it), otherwise `null`.
  ReactionLabel? add(DateTime at, SmileInput? face) {
    ReactionLabel? reading;
    final start = _windowStart;
    if (start == null || at.isBefore(start)) {
      // First frame, or the clock went backwards: start afresh.
      _startWindow(at);
    } else if (at.difference(start) >= config.readingInterval) {
      reading = _label();
      _startWindow(at);
    }
    _observe(at, face);
    return reading;
  }

  /// Forgets everything, including a half-finished interval (no label is
  /// made for it). Called when the camera stops.
  void reset() {
    _windowStart = null;
    _usableFrames = 0;
    _smilingFrames = 0;
    _unusableFrames = 0;
    _lastUsableAt = null;
    _smoothed = null;
    _smiling = false;
    _lastReadability = null;
  }

  void _startWindow(DateTime at) {
    _windowStart = at;
    _usableFrames = 0;
    _smilingFrames = 0;
    _unusableFrames = 0;
  }

  void _observe(DateTime at, SmileInput? face) {
    _lastReadability = face == null
        ? FaceReadability.noFace
        : _usable(face)
        ? FaceReadability.readable
        : FaceReadability.headTurned;
    if (face == null || !_usable(face)) {
      // The average and the smiling state are kept, so a face lost for a
      // frame or two carries on where it was.
      _unusableFrames++;
      return;
    }
    final score = face.score.clamp(0.0, 1.0);
    final previous = _smoothed;
    final last = _lastUsableAt;
    final tau = config.smoothing.inMicroseconds;
    final dt = last == null
        ? 0
        : math.max(at.difference(last).inMicroseconds, 0);
    if (previous == null ||
        last == null ||
        tau <= 0 ||
        dt > _forgetAfter * tau) {
      // First face, or the face was gone so long that the old average says
      // nothing any more: start from this frame.
      _smoothed = score;
      _smiling = false;
    } else {
      // Exponential moving average with a time constant: the weight of the
      // new frame depends on the time since the last one, not on the frame
      // rate.
      final alpha = 1 - math.exp(-dt / tau);
      _smoothed = previous + alpha * (score - previous);
    }
    _lastUsableAt = at;
    final smoothed = _smoothed!;
    if (_smiling) {
      if (smoothed < config.smileOff) _smiling = false;
    } else {
      if (smoothed >= config.smileOn) _smiling = true;
    }
    _usableFrames++;
    if (_smiling) _smilingFrames++;
  }

  bool _usable(SmileInput face) {
    final yaw = face.yaw;
    final pitch = face.pitch;
    if (yaw != null && yaw.abs() > config.maxYaw) return false;
    if (pitch != null && pitch.abs() > config.maxPitch) return false;
    return true;
  }

  ReactionLabel _label() {
    if (_unusableFrames >= _usableFrames) return ReactionLabel.unknown;
    if (_smilingFrames >= config.minSmileShare * _usableFrames) {
      return ReactionLabel.positive;
    }
    return ReactionLabel.neutral;
  }
}
