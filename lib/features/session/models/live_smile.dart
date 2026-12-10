import 'package:equatable/equatable.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';

/// Whether the reaction reader could use the face in the latest frame.
enum FaceReadability {
  readable,

  /// No face in view, or the engine gave no smile values.
  noFace,

  /// The head is turned or tipped too far for the smile values to be
  /// trusted (`SmileRuleConfig.maxYaw` / `maxPitch`).
  headTurned,
}

/// What the smile rule is seeing right now, updated every frame: for the
/// live meter in the camera view shown to the jury. Only numbers, no image.
///
/// Not the saved result: that is the reaction label made every
/// `SmileRuleConfig.readingInterval`.
class LiveSmile extends Equatable {
  const LiveSmile({
    required this.score,
    required this.readability,
    required this.isSmiling,
    required this.smileOn,
    required this.smileOff,
  });

  /// The smoothed smile score, 0 to 1. `null` before the first readable
  /// frame.
  final double? score;
  final FaceReadability readability;

  /// Whether the smile rule counts the face as smiling right now (score
  /// above [smileOn], until it drops below [smileOff]).
  final bool isSmiling;

  /// The label for this moment, by the same rule as the saved readings but
  /// without waiting for a reading interval to end: unknown when the face
  /// can't be read, positive while smiling, neutral otherwise.
  ReactionLabel get label => readability != FaceReadability.readable
      ? ReactionLabel.unknown
      : isSmiling
      ? ReactionLabel.positive
      : ReactionLabel.neutral;

  /// The score at which the face starts counting as smiling.
  final double smileOn;

  /// The score below which it stops counting as smiling.
  final double smileOff;

  @override
  List<Object?> get props => [score, readability, isSmiling, smileOn, smileOff];
}
