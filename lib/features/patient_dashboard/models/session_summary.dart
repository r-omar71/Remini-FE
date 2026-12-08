import 'package:equatable/equatable.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';

/// Whether a session ran to the end. Codes match `sessions.status`.
enum SessionStatus {
  inProgress('in_progress'),
  completed('completed'),
  endedEarly('ended_early');

  const SessionStatus(this.code);

  final String code;

  static SessionStatus fromCode(String code) => values.firstWhere(
    (status) => status.code == code,
    orElse: () => SessionStatus.completed,
  );
}

/// One finished session, as listed on the dashboard.
///
/// Matches one item of `sessions` in `GET /patients/{patient_id}/sessions`
/// (`SessionCard`, card BE-05); `GET /sessions/{id}` has the same fields.
/// `actual_duration` may be `null` (read as zero).
class SessionSummary extends Equatable {
  const SessionSummary({
    required this.id,
    required this.startTime,
    required this.actualDuration,
    required this.status,
    required this.photosShown,
    required this.positiveCount,
    required this.neutralCount,
    this.negativeCount = 0,
    this.unknownCount = 0,
  });

  factory SessionSummary.fromJson(Map<String, Object?> json) => SessionSummary(
    id: json['session_id']! as String,
    // The API sends UTC; screens show local time.
    startTime: DateTime.parse(json['start_time']! as String).toLocal(),
    actualDuration: Duration(seconds: (json['actual_duration'] as int?) ?? 0),
    status: SessionStatus.fromCode(json['status']! as String),
    photosShown: json['photos_shown']! as int,
    positiveCount: json['positive_count']! as int,
    neutralCount: json['neutral_count']! as int,
    negativeCount: (json['negative_count'] as int?) ?? 0,
    unknownCount: (json['unknown_count'] as int?) ?? 0,
  );

  final String id;
  final DateTime startTime;

  /// Time the photos were on screen, pauses not counted.
  final Duration actualDuration;
  final SessionStatus status;
  final int photosShown;
  final int positiveCount;
  final int neutralCount;
  final int negativeCount;
  final int unknownCount;

  int countOf(ReactionLabel label) => switch (label) {
    ReactionLabel.positive => positiveCount,
    ReactionLabel.neutral => neutralCount,
    ReactionLabel.negative => negativeCount,
    ReactionLabel.unknown => unknownCount,
  };

  /// Reactions where a face was read (everything except unknown).
  int get readReactions => positiveCount + neutralCount + negativeCount;

  /// Same rule as the backend's `percent_positive` (card BE-06):
  /// positive ÷ (all reactions except unknown) × 100, rounded; 0 when no
  /// face was read.
  int get percentPositive => percentOf(ReactionLabel.positive);

  int get percentNeutral => percentOf(ReactionLabel.neutral);

  int percentOf(ReactionLabel label) {
    if (label == ReactionLabel.unknown || readReactions == 0) return 0;
    return (countOf(label) * 100 / readReactions).round();
  }

  @override
  List<Object?> get props => [
    id,
    startTime,
    actualDuration,
    status,
    photosShown,
    positiveCount,
    neutralCount,
    negativeCount,
    unknownCount,
  ];
}
