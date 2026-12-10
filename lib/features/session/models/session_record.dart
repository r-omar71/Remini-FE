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

/// A photo that was shown, and every reaction read while it was on screen.
class ShownPhoto extends Equatable {
  const ShownPhoto({
    required this.memoryId,
    required this.displayOrder,
    required this.shownAt,
    this.readings = const [],
  });

  final String memoryId;

  /// 1, 2, 3 ... in the order shown.
  final int displayOrder;
  final DateTime shownAt;

  /// Every label the camera read for this photo, oldest first. The backend
  /// keeps one reaction per photo: see [reaction].
  final List<RecordedReaction> readings;

  ShownPhoto withReading(RecordedReaction reading) => ShownPhoto(
    memoryId: memoryId,
    displayOrder: displayOrder,
    shownAt: shownAt,
    readings: [...readings, reading],
  );

  /// The one reaction saved for this photo (team decision: one reaction per
  /// photo), or `null` when nothing was read.
  ///
  /// It is the label read most often. On a tie, the tied label read most
  /// recently wins. Its time is the last time that label was read.
  RecordedReaction? get reaction {
    final counts = <ReactionLabel, int>{};
    final last = <ReactionLabel, int>{};
    for (final (i, reading) in readings.indexed) {
      counts[reading.label] = (counts[reading.label] ?? 0) + 1;
      last[reading.label] = i;
    }
    ReactionLabel? best;
    for (final label in counts.keys) {
      if (best == null ||
          counts[label]! > counts[best]! ||
          (counts[label] == counts[best] && last[label]! > last[best]!)) {
        best = label;
      }
    }
    if (best == null) return null;
    return readings[last[best]!];
  }

  @override
  List<Object?> get props => [memoryId, displayOrder, shownAt, readings];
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

  /// How many photos got [label] as their one reaction. Photos with no
  /// reaction count for no label (only in [shownPhotos]), as on the server.
  int count(ReactionLabel label) => countOf(shownPhotos, label);

  /// The server's `percent_positive`: positive ÷ (positive + neutral +
  /// negative) × 100, rounded; unknown and photos with no reaction left
  /// out; 0 when there is nothing to count.
  int get percentPositive => percentPositiveOf(shownPhotos);

  /// [count] for any list of photos, such as a session still running.
  static int countOf(List<ShownPhoto> photos, ReactionLabel label) =>
      photos.where((p) => p.reaction?.label == label).length;

  /// [percentPositive] for any list of photos, such as a session still
  /// running.
  static int percentPositiveOf(List<ShownPhoto> photos) {
    final positive = countOf(photos, ReactionLabel.positive);
    final read =
        positive +
        countOf(photos, ReactionLabel.neutral) +
        countOf(photos, ReactionLabel.negative);
    if (read == 0) return 0;
    return (positive * 100 / read).round();
  }

  /// The `POST /sessions` body (`SessionCreate` in the API contract 0.1.1).
  /// The server refuses any other key, at any level.
  Map<String, Object?> toJson() {
    final start = _iso(startTime);
    var end = _iso(endTime);
    // Times are sent in whole seconds, and the server needs end_time after
    // start_time: a session ended within its first second ends 1 s later.
    if (end.compareTo(start) <= 0) {
      end = _iso(_wholeSecond(startTime).add(const Duration(seconds: 1)));
    }
    return {
      'session_id': sessionId,
      'patient_id': patientId,
      'start_time': start,
      'end_time': end,
      'planned_duration': plannedDuration?.inSeconds,
      'actual_duration': actualDuration.inSeconds,
      'status': status.code,
      'session_memories': [
        for (final photo in shownPhotos)
          {
            'memory_id': photo.memoryId,
            'display_order': photo.displayOrder,
            'shown_at': _iso(photo.shownAt),
            'reaction': switch (photo.reaction) {
              final reaction? => {
                'emotion_type': reaction.label.code,
                // The smile reader gives no score in Sprint 1.
                'confidence_score': null,
                'model_version': modelVersion,
                'recorded_at': _iso(reaction.recordedAt),
              },
              null => null,
            },
          },
      ],
    };
  }

  static DateTime _wholeSecond(DateTime time) {
    final utc = time.toUtc();
    return DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
    );
  }

  /// `2026-12-10T10:00:05Z`: UTC, whole seconds.
  static String _iso(DateTime time) =>
      '${_wholeSecond(time).toIso8601String().split('.').first}Z';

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
