import 'package:equatable/equatable.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';

/// One photo shown in a session and the reaction read for it.
class SessionMemory extends Equatable {
  const SessionMemory({
    required this.memoryId,
    required this.description,
    required this.imageUrl,
    required this.displayOrder,
    required this.shownAt,
    required this.reaction,
    this.hasReaction = true,
    this.shownFor,
  });

  /// One item of `memories` in `GET /sessions/{id}`: one `reaction`
  /// object per photo, or `null` when no face was detected for it.
  factory SessionMemory.fromJson(Map<String, Object?> json) => SessionMemory(
    memoryId: json['memory_id']! as String,
    description: (json['description'] as String?) ?? '',
    imageUrl: json['image_url']! as String,
    displayOrder: json['display_order']! as int,
    shownAt: DateTime.parse(json['shown_at']! as String).toLocal(),
    // No reaction shows as "unknown", like a photo where no face was read.
    reaction: switch (json['reaction']) {
      {'emotion_type': final String type} => ReactionLabel.fromCode(type),
      _ => ReactionLabel.unknown,
    },
    hasReaction: json['reaction'] != null,
  );

  final String memoryId;

  /// Typed by the relative; shown as typed, never translated.
  final String description;
  final String imageUrl;

  /// 1, 2, 3 ... in the order shown.
  final int displayOrder;
  final DateTime shownAt;

  /// The photo's reaction; [ReactionLabel.unknown] when there was none.
  final ReactionLabel reaction;

  /// Whether the server sent a reaction for this photo (`reaction` was not
  /// `null`). Without one the photo only counts in `photos_shown`.
  final bool hasReaction;

  /// How long the photo was on screen: until the next photo, or until the
  /// session ended for the last one.
  final Duration? shownFor;

  SessionMemory withShownFor(Duration duration) => SessionMemory(
    memoryId: memoryId,
    description: description,
    imageUrl: imageUrl,
    displayOrder: displayOrder,
    shownAt: shownAt,
    reaction: reaction,
    hasReaction: hasReaction,
    shownFor: duration,
  );

  @override
  List<Object?> get props => [
    memoryId,
    description,
    imageUrl,
    displayOrder,
    shownAt,
    reaction,
    hasReaction,
    shownFor,
  ];
}

/// One session with every photo shown (`GET /sessions/{id}`, card BE-06).
///
/// `end_time` and `actual_duration` may be `null` (a session still in
/// progress); there is no `planned_duration` in this response.
class SessionDetails extends Equatable {
  const SessionDetails({
    required this.summary,
    required this.patientId,
    required this.memories,
    this.endTime,
  });

  factory SessionDetails.fromJson(Map<String, Object?> json) {
    final summary = SessionSummary.fromJson(json);
    final endTime = switch (json['end_time']) {
      final String time => DateTime.parse(time).toLocal(),
      _ => null,
    };
    final memories = [
      for (final item in (json['memories'] as List<Object?>?) ?? const [])
        SessionMemory.fromJson(item! as Map<String, Object?>),
    ]..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    // Time on screen = gap to the next photo (the last one runs to the end).
    final timed = <SessionMemory>[];
    for (var i = 0; i < memories.length; i++) {
      final until = i + 1 < memories.length
          ? memories[i + 1].shownAt
          : endTime ?? summary.startTime.add(summary.actualDuration);
      final gap = until.difference(memories[i].shownAt);
      timed.add(gap.isNegative ? memories[i] : memories[i].withShownFor(gap));
    }

    return SessionDetails(
      summary: summary,
      patientId: json['patient_id']! as String,
      endTime: endTime,
      memories: timed,
    );
  }

  /// Date, duration, status and counts, as on the dashboard row.
  final SessionSummary summary;
  final String patientId;
  final DateTime? endTime;
  final List<SessionMemory> memories;

  @override
  List<Object?> get props => [summary, patientId, endTime, memories];
}
