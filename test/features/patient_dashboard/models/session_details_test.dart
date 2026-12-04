import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_details.dart';

Map<String, Object?> _memory(int order, String shownAt, String label) => {
  'memory_id': 'm$order',
  'description': 'Photo $order',
  'image_url': 'http://x/$order.jpg',
  'display_order': order,
  'shown_at': shownAt,
  'positive_count': label == 'positive' ? 1 : 0,
  'neutral_count': label == 'neutral' ? 1 : 0,
  'negative_count': 0,
  'unknown_count': label == 'unknown' ? 1 : 0,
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
      'photos_shown': 3,
      'positive_count': 1,
      'neutral_count': 1,
      'negative_count': 0,
      'unknown_count': 1,
      'memories': [
        _memory(2, '2026-12-03T10:30:40Z', 'neutral'),
        _memory(1, '2026-12-03T10:30:00Z', 'positive'),
        _memory(3, '2026-12-03T10:31:25Z', 'unknown'),
      ],
    });

    final memories = details.memories;
    expect(memories.map((m) => m.displayOrder), [1, 2, 3]);
    expect(memories.map((m) => m.reaction), [
      ReactionLabel.positive,
      ReactionLabel.neutral,
      ReactionLabel.unknown,
    ]);
    expect(memories.map((m) => m.shownFor?.inSeconds), [40, 45, 35]);
  });
}
