import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/live_smile.dart';
import 'package:remini/features/session/models/smile_rule.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 10, 10);
  const frame = Duration(milliseconds: 33); // About 30 frames a second.

  SmileInput face(double smile, {double? yaw, double? pitch}) =>
      SmileInput(smileLeft: smile, smileRight: smile, yaw: yaw, pitch: pitch);

  /// Feeds [count] frames [step] apart starting at [from], each from
  /// [input], and returns the labels made along the way.
  List<ReactionLabel> feed(
    SmileRule rule,
    SmileInput? Function(int i) input, {
    required int count,
    DateTime? from,
    Duration step = frame,
  }) {
    final start = from ?? t0;
    return [
      for (var i = 0; i < count; i++) ?rule.add(start.add(step * i), input(i)),
    ];
  }

  /// Runs one full interval of [input] and returns its label, read by the
  /// first frame of the next interval.
  ReactionLabel interval(
    SmileInput? Function(int i) input, {
    SmileRuleConfig config = SmileRuleConfig.standard,
    Duration step = frame,
  }) {
    final rule = SmileRule(config: config);
    final count = config.readingInterval.inMicroseconds ~/ step.inMicroseconds;
    expect(feed(rule, input, count: count, step: step), isEmpty);
    final label = rule.add(t0.add(config.readingInterval), null);
    expect(label, isNotNull);
    return label!;
  }

  group('SmileInput', () {
    test('reads the MediaPipe blendshape names', () {
      final input = SmileInput.fromExpressions(
        {'mouthSmileLeft': 0.8, 'mouthSmileRight': 0.4, 'browInnerUp': 0.1},
        yaw: 5,
        pitch: -3,
      )!;
      expect(input.smileLeft, 0.8);
      expect(input.smileRight, 0.4);
      expect(input.yaw, 5);
      expect(input.pitch, -3);
    });

    test('is null when a smile value is missing', () {
      expect(SmileInput.fromExpressions({'mouthSmileLeft': 0.8}), isNull);
      expect(SmileInput.fromExpressions(const {}), isNull);
    });

    test('scores the mean of both mouth corners', () {
      expect(
        const SmileInput(smileLeft: 0.9, smileRight: 0.3).score,
        closeTo(0.6, 1e-9),
      );
    });
  });

  group('SmileRule labels', () {
    test('a clear smile is positive', () {
      expect(interval((_) => face(0.8)), ReactionLabel.positive);
    });

    test('a resting face is neutral', () {
      expect(interval((_) => face(0.1)), ReactionLabel.neutral);
    });

    test('a smile exactly at the on threshold counts', () {
      expect(interval((_) => face(0.5)), ReactionLabel.positive);
    });

    test('a smile just under the on threshold does not', () {
      expect(interval((_) => face(0.49)), ReactionLabel.neutral);
    });

    test('a one-sided smile counts when the mean is high enough', () {
      expect(
        interval((_) => const SmileInput(smileLeft: 0.9, smileRight: 0.3)),
        ReactionLabel.positive,
      );
    });

    test('no face is unknown', () {
      expect(interval((_) => null), ReactionLabel.unknown);
    });

    test('a face without smile values is unknown', () {
      expect(
        interval((_) => SmileInput.fromExpressions(const {})),
        ReactionLabel.unknown,
      );
    });

    test('a head turned far to either side is unknown', () {
      expect(interval((_) => face(0.9, yaw: 50)), ReactionLabel.unknown);
      expect(interval((_) => face(0.9, yaw: -50)), ReactionLabel.unknown);
    });

    test('a head tipped far up or down is unknown', () {
      expect(interval((_) => face(0.9, pitch: 45)), ReactionLabel.unknown);
      expect(interval((_) => face(0.9, pitch: -45)), ReactionLabel.unknown);
    });

    test('a head turned a little is still read', () {
      expect(
        interval((_) => face(0.9, yaw: 20, pitch: -15)),
        ReactionLabel.positive,
      );
    });

    test('a face in most frames is read; in half or fewer it is unknown', () {
      // 60 frames: face in the first 40.
      expect(interval((i) => i < 40 ? face(0.1) : null), ReactionLabel.neutral);
      // Face in exactly half.
      expect(
        interval((i) => i.isEven ? face(0.8) : null),
        ReactionLabel.unknown,
      );
    });

    test('positive needs a smile in at least half of the usable frames', () {
      // Neutral for the first third of the interval, then a big smile.
      expect(
        interval((i) => i < 20 ? face(0) : face(1)),
        ReactionLabel.positive,
      );
      // Neutral for 70 %, then a big smile.
      expect(
        interval((i) => i < 42 ? face(0) : face(1)),
        ReactionLabel.neutral,
      );
    });

    test('never gives negative', () {
      final rule = SmileRule();
      final labels = feed(
        rule,
        (i) => switch (i % 7) {
          0 => null,
          1 || 2 => face(0.9),
          3 => face(0.4, yaw: 80),
          _ => face(0.05),
        },
        count: 3000,
      );
      expect(labels, isNotEmpty);
      expect(labels, isNot(contains(ReactionLabel.negative)));
    });
  });

  group('SmileRule smoothing and hysteresis', () {
    test('a single smiling frame does not make it positive', () {
      final rule = SmileRule();
      feed(rule, (i) => face(i == 10 ? 1 : 0.1), count: 20);
      expect(rule.isSmiling, isFalse);
    });

    test('flicker around the on threshold does not switch it on', () {
      // Every other frame jumps above smileOn; the average stays below.
      expect(
        interval((i) => face(i.isEven ? 0.25 : 0.65)),
        ReactionLabel.neutral,
      );
    });

    test('a short dip below the off threshold does not switch it off', () {
      final rule = SmileRule();
      feed(rule, (_) => face(0.8), count: 30);
      expect(rule.isSmiling, isTrue);
      // Two frames of a fully relaxed mouth, then smiling again.
      final next = t0.add(frame * 30);
      feed(rule, (i) => face(i < 2 ? 0 : 0.8), count: 10, from: next);
      expect(rule.isSmiling, isTrue);
    });

    test('a score between the thresholds keeps the current state', () {
      final smiling = SmileRule();
      feed(smiling, (_) => face(0.8), count: 30);
      feed(smiling, (_) => face(0.4), count: 60, from: t0.add(frame * 30));
      expect(smiling.isSmiling, isTrue);

      final resting = SmileRule();
      feed(resting, (_) => face(0.1), count: 30);
      feed(resting, (_) => face(0.4), count: 60, from: t0.add(frame * 30));
      expect(resting.isSmiling, isFalse);
    });

    test('a smile that fades away switches off below the off threshold', () {
      final rule = SmileRule();
      feed(rule, (_) => face(0.8), count: 30);
      feed(rule, (_) => face(0.1), count: 60, from: t0.add(frame * 30));
      expect(rule.isSmiling, isFalse);
      expect(rule.smoothedScore, lessThan(SmileRuleConfig.standard.smileOff));
    });

    test('smooths the same at 15 and at 30 frames a second', () {
      double after(Duration step) {
        final rule = SmileRule();
        rule.add(t0, face(0));
        final count = 300 ~/ step.inMilliseconds;
        for (var i = 1; i <= count; i++) {
          rule.add(t0.add(step * i), face(1));
        }
        return rule.smoothedScore!;
      }

      final slow = after(const Duration(milliseconds: 60));
      final fast = after(const Duration(milliseconds: 30));
      // One time constant: about two thirds of the way.
      expect(fast, closeTo(0.63, 0.02));
      expect(slow, closeTo(fast, 0.01));
    });

    test('a lost frame keeps the average', () {
      final rule = SmileRule();
      feed(rule, (_) => face(0.8), count: 30);
      rule.add(t0.add(frame * 30), null);
      expect(rule.isSmiling, isTrue);
      rule.add(t0.add(frame * 31), face(0.4));
      expect(rule.isSmiling, isTrue);
    });

    test('a face gone for long starts afresh', () {
      final rule = SmileRule();
      feed(rule, (_) => face(0.8), count: 30);
      // Back after three seconds with a score between the thresholds.
      rule.add(t0.add(frame * 30 + const Duration(seconds: 3)), face(0.4));
      expect(rule.isSmiling, isFalse);
      expect(rule.smoothedScore, 0.4);
    });
  });

  group('SmileRule timing', () {
    test('makes one label per interval, at any frame rate', () {
      for (final step in const [
        Duration(milliseconds: 33),
        Duration(milliseconds: 66),
        Duration(milliseconds: 100),
      ]) {
        final rule = SmileRule();
        final count =
            const Duration(seconds: 10).inMicroseconds ~/ step.inMicroseconds;
        final labels = feed(rule, (_) => face(0.8), count: count, step: step);
        // 10 s of frames close the first four 2 s intervals.
        expect(labels, hasLength(4), reason: '$step');
        expect(labels.toSet(), {ReactionLabel.positive});
      }
    });

    test('follows the configured interval', () {
      final rule = SmileRule(
        config: const SmileRuleConfig(readingInterval: Duration(seconds: 1)),
      );
      final labels = feed(rule, (_) => face(0.1), count: 100);
      expect(labels, hasLength(3)); // 3.3 s of frames.
    });

    test('each interval is labelled from its own frames', () {
      final rule = SmileRule();
      final labels = feed(
        rule,
        (i) => i < 60 ? face(0.9) : (i < 120 ? face(0.05) : null),
        count: 184,
      );
      expect(labels, [
        ReactionLabel.positive,
        ReactionLabel.neutral,
        ReactionLabel.unknown,
      ]);
    });

    test('reset drops a half-finished interval', () {
      final rule = SmileRule();
      feed(rule, (_) => face(0.9), count: 50);
      rule.reset();
      expect(rule.smoothedScore, isNull);
      expect(rule.isSmiling, isFalse);
      // A fresh interval starts with the next frame.
      final later = t0.add(const Duration(seconds: 30));
      expect(rule.add(later, face(0.1)), isNull);
      expect(
        rule.add(later.add(const Duration(seconds: 2)), face(0.1)),
        ReactionLabel.neutral,
      );
    });

    test('a clock that goes backwards starts a new interval', () {
      final rule = SmileRule();
      feed(rule, (_) => face(0.9), count: 30);
      expect(
        rule.add(t0.subtract(const Duration(seconds: 5)), face(0.9)),
        isNull,
      );
      expect(
        rule.add(t0.subtract(const Duration(seconds: 3)), face(0.9)),
        ReactionLabel.positive,
      );
    });
  });

  group('lastReadability', () {
    test('says whether the latest frame could be read, and why not', () {
      final rule = SmileRule();
      expect(rule.lastReadability, isNull);
      rule.add(t0, face(0.6));
      expect(rule.lastReadability, FaceReadability.readable);
      rule.add(t0.add(frame), face(0.6, yaw: 60));
      expect(rule.lastReadability, FaceReadability.headTurned);
      rule.add(t0.add(frame * 2), null);
      expect(rule.lastReadability, FaceReadability.noFace);
      rule.reset();
      expect(rule.lastReadability, isNull);
    });
  });
}
