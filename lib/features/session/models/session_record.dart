import 'package:equatable/equatable.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';

/// One reaction read while a photo was on screen.
class RecordedReaction extends Equatable {
  const RecordedReaction({required this.label, required this.recordedAt});

  final ReactionLabel label;
  final DateTime recordedAt;

  @override
  List<Object?> get props => [label, recordedAt];
}

/// A photo that was shown, and the reactions read while it was on screen.
class ShownPhoto extends Equatable {
  const ShownPhoto({
    required this.memoryId,
    required this.displayOrder,
    required this.shownAt,
    this.reactions = const [],
  });

  final String memoryId;

  /// 1, 2, 3 ... in the order shown.
  final int displayOrder;
  final DateTime shownAt;
  final List<RecordedReaction> reactions;

  ShownPhoto withReaction(RecordedReaction reaction) => ShownPhoto(
    memoryId: memoryId,
    displayOrder: displayOrder,
    shownAt: shownAt,
    reactions: [...reactions, reaction],
  );

  @override
  List<Object?> get props => [memoryId, displayOrder, shownAt, reactions];
}

/// A finished session, ready to save with `POST /sessions` (card BE-04).
class SessionRecord extends Equatable {
  const SessionRecord({
    required this.sessionId,
    required this.patientId,
    required this.startTime,
    required this.endTime,
    required this.plannedDuration,
    required this.actualDuration,
    required this.status,
    required this.shownPhotos,
    required this.modelVersion,
  });

  /// Made by the app, so sending the same session twice saves it once.
  final String sessionId;
  final String patientId;
  final DateTime startTime;
  final DateTime endTime;
  final Duration? plannedDuration;

  /// Time on screen, pauses not counted.
  final Duration actualDuration;
  final SessionStatus status;
  final List<ShownPhoto> shownPhotos;

  /// Which reaction reader produced the labels, e.g. `smile-v1`.
  final String modelVersion;

  Iterable<RecordedReaction> get _reactions =>
      shownPhotos.expand((p) => p.reactions);

  int count(ReactionLabel label) =>
      _reactions.where((r) => r.label == label).length;

  /// Positive ÷ every reaction except unknown, as the backend works it out.
  int get percentPositive {
    final read = _reactions.where((r) => r.label != ReactionLabel.unknown);
    if (read.isEmpty) return 0;
    return (count(ReactionLabel.positive) * 100 / read.length).round();
  }

  /// The `POST /sessions` body from the API contract (card BE-02).
  Map<String, Object?> toJson() => {
    'session_id': sessionId,
    'patient_id': patientId,
    'start_time': _iso(startTime),
    'end_time': _iso(endTime),
    'planned_duration': plannedDuration?.inSeconds,
    'actual_duration': actualDuration.inSeconds,
    'status': status.code,
    'shown_memories': [
      for (final photo in shownPhotos)
        {
          'memory_id': photo.memoryId,
          'display_order': photo.displayOrder,
          'shown_at': _iso(photo.shownAt),
          'reactions': [
            for (final reaction in photo.reactions)
              {
                'emotion_type': reaction.label.code,
                'model_version': modelVersion,
                'recorded_at': _iso(reaction.recordedAt),
              },
          ],
        },
    ],
  };

  static String _iso(DateTime time) =>
      '${time.toUtc().toIso8601String().split('.').first}Z';

  @override
  List<Object?> get props => [
    sessionId,
    patientId,
    startTime,
    endTime,
    plannedDuration,
    actualDuration,
    status,
    shownPhotos,
    modelVersion,
  ];
}
