import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_details.dart';

Map<String, Object?> _memory(int order, String shownAt, String? emotion) => {
  'memory_id': 'a1b2c3d4-0000-0000-0000-00000000010$order',
  'description': 'Photo $order',
  'image_url': 'http://x/$order.jpg',
  'display_order': order,
  'shown_at': shownAt,
  'reaction': emotion == null
      ? null
      : {
          'emotion_type': emotion,
          'confidence_score': null,
          'model_version': 'smile-v1',
          'recorded_at': shownAt,
        },
};

void main() {
  test('reads GET /sessions/{id}: photos in order, label and time shown', () {
    final details = SessionDetails.fromJson({
      'session_id': 's1',
      'patient_id': 'p1',
      'start_time': '2026-12-03T10:30:00Z',
      'end_time': '2026-12-03T10:32:00Z',
      'actual_duration': 120,
      'status': 'completed',
      'photos_shown': 4,
      'positive_count': 1,
      'neutral_count': 1,
      'negative_count': 0,
      'unknown_count': 1,
      'percent_positive': 50,
      'memories': [
        _memory(1, '2026-12-03T10:30:00Z', 'positive'),
        _memory(2, '2026-12-03T10:30:40Z', 'neutral'),
        _memory(3, '2026-12-03T10:31:25Z', 'unknown'),
        _memory(4, '2026-12-03T10:31:45Z', null),
      ],
    });

    final memories = details.memories;
    expect(memories.map((m) => m.displayOrder), [1, 2, 3, 4]);
    expect(memories.map((m) => m.reaction), [
      ReactionLabel.positive,
      ReactionLabel.neutral,
      ReactionLabel.unknown,
      // No reaction shows as unknown, as before.
      ReactionLabel.unknown,
    ]);
    expect(memories.map((m) => m.hasReaction), [true, true, true, false]);
    expect(memories.map((m) => m.shownFor?.inSeconds), [40, 45, 20, 15]);
    expect(details.summary.percentPositive, 50);
  });

  test('a session with no end_time and no actual_duration still reads', () {
    final details = SessionDetails.fromJson({
      'session_id': 's1',
      'patient_id': 'p1',
      'start_time': '2026-12-03T10:30:00Z',
      'end_time': null,
      'actual_duration': null,
      'status': 'in_progress',
      'photos_shown': 0,
      'positive_count': 0,
      'neutral_count': 0,
      'negative_count': 0,
      'unknown_count': 0,
      'percent_positive': 0,
      'memories': <Object?>[],
    });

    expect(details.endTime, isNull);
    expect(details.summary.actualDuration, Duration.zero);
    expect(details.memories, isEmpty);
  });
}
