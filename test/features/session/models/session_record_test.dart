import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/session/models/session_record.dart';

const _positive = ReactionLabel.positive;
const _neutral = ReactionLabel.neutral;
const _unknown = ReactionLabel.unknown;

/// A photo shown at 10:00:00 with one reading per label, a second apart.
ShownPhoto _photo(List<ReactionLabel> labels, {int order = 1}) => ShownPhoto(
  memoryId: 'a1b2c3d4-0000-0000-0000-00000000010$order',
  displayOrder: order,
  shownAt: DateTime.utc(2026, 12, 10, 10),
  readings: [
    for (final (i, label) in labels.indexed)
      RecordedReaction(
        label: label,
        recordedAt: DateTime.utc(2026, 12, 10, 10, 0, i + 1),
      ),
  ],
);

SessionRecord _record(
  List<ShownPhoto> photos, {
  DateTime? start,
  DateTime? end,
}) => SessionRecord(
  sessionId: '3f0c6c2e-8a51-4a57-9d43-2b6f1c0e9a11',
  patientId: 'a1b2c3d4-0000-0000-0000-000000000001',
  startTime: start ?? DateTime.utc(2026, 12, 10, 10),
  endTime: end ?? DateTime.utc(2026, 12, 10, 10, 10),
  plannedDuration: null,
  actualDuration: const Duration(minutes: 10),
  status: SessionStatus.completed,
  shownPhotos: photos,
  modelVersion: 'smile-v1',
);

void main() {
  group('one reaction per photo', () {
    test('is the label read most often, timed at its last reading', () {
      final reaction = _photo([
        _positive,
        _neutral,
        _positive,
        _neutral,
        _neutral,
        _unknown,
      ]).reaction!;
      expect(reaction.label, _neutral);
      expect(reaction.recordedAt, DateTime.utc(2026, 12, 10, 10, 0, 5));
    });

    test('on a tie, the tied label read most recently wins', () {
      final reaction = _photo([
        _neutral,
        _positive,
        _positive,
        _neutral,
        _unknown,
      ]).reaction!;
      // positive and neutral both 2; neutral's last reading (4 s) is later.
      expect(reaction.label, _neutral);
      expect(reaction.recordedAt, DateTime.utc(2026, 12, 10, 10, 0, 4));
    });

    test('is null when nothing was read', () {
      expect(_photo([]).reaction, isNull);
      final memory =
          (_record([_photo([])]).toJson()['session_memories']! as List).single;
      expect((memory as Map)['reaction'], isNull);
    });

    test('is sent as one reaction object', () {
      final memory =
          (_record([
                    _photo([_positive, _positive, _neutral]),
                  ]).toJson()['session_memories']!
                  as List)
              .single;
      expect((memory as Map)['reaction'], {
        'emotion_type': 'positive',
        'confidence_score': null,
        'model_version': 'smile-v1',
        'recorded_at': '2026-12-10T10:00:02Z',
      });
    });
  });

  test('counts and percent positive follow the server rules', () {
    final record = _record([
      _photo([_positive, _positive, _neutral], order: 1), // positive
      _photo([_neutral], order: 2), // neutral
      _photo([_positive, _unknown, _unknown], order: 3), // unknown
      _photo([], order: 4), // no reaction
    ]);
    expect(record.count(_positive), 1);
    expect(record.count(_neutral), 1);
    expect(record.count(_unknown), 1);
    expect(record.shownPhotos, hasLength(4));
    // 1 ÷ (1 + 1 + 0): unknown and no reaction are left out.
    expect(record.percentPositive, 50);
    expect(_record([_photo([])]).percentPositive, 0);
  });

  test('end_time is always after start_time, in whole seconds', () {
    final start = DateTime.utc(2026, 12, 10, 10, 0, 0, 300);
    final body = _record(
      [],
      start: start,
      end: start.add(const Duration(milliseconds: 400)),
    ).toJson();
    expect(body['start_time'], '2026-12-10T10:00:00Z');
    expect(body['end_time'], '2026-12-10T10:00:01Z');
  });

  test('times are sent in UTC ending in Z', () {
    final body = _record(
      [],
      start: DateTime.parse('2026-12-10T13:00:00+03:00'),
    ).toJson();
    expect(body['start_time'], '2026-12-10T10:00:00Z');
  });
}
