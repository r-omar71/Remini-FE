import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';

void main() {
  group('SessionSummary', () {
    test('reads one item of GET /patients/{id}/sessions', () {
      final session = SessionSummary.fromJson(const {
        'session_id': '00000000-0000-4000-8000-000000000200',
        'start_time': '2026-11-26T10:00:05Z',
        'actual_duration': 905,
        'status': 'ended_early',
        'photos_shown': 10,
        'positive_count': 7,
        'neutral_count': 3,
        'negative_count': 0,
        'unknown_count': 0,
      });

      expect(session.startTime.toUtc(), DateTime.utc(2026, 11, 26, 10, 0, 5));
      expect(session.actualDuration, const Duration(seconds: 905));
      expect(session.status, SessionStatus.endedEarly);
      expect(session.percentPositive, 70);
      expect(session.percentNeutral, 30);
    });

    test('leaves unknown reactions out of the percentages', () {
      final session = SessionSummary(
        id: 'a',
        startTime: DateTime(2026),
        actualDuration: Duration.zero,
        status: SessionStatus.completed,
        photosShown: 8,
        positiveCount: 5,
        neutralCount: 2,
        unknownCount: 1,
      );

      expect(session.percentPositive, 71); // 5 / 7
    });

    test('is 0% when no face was read', () {
      final session = SessionSummary(
        id: 'a',
        startTime: DateTime(2026),
        actualDuration: Duration.zero,
        status: SessionStatus.completed,
        photosShown: 2,
        positiveCount: 0,
        neutralCount: 0,
        unknownCount: 2,
      );

      expect(session.percentPositive, 0);
    });
  });
}
