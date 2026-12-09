import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/patient.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/models/session_record.dart';
import 'package:remini/features/session/repository/session_repository.dart';

import '../helpers/contract.dart';
import '../helpers/pump_app.dart';

/// Answers every request with the contract's own example.
class _ContractExampleApi implements PatientApi {
  @override
  Future<Object?> getPatient(String patientId) async =>
      contractExample('patient_out');

  @override
  Future<Object?> getSessionPhotos(String patientId) async =>
      contractExample('session_photos_out');

  @override
  Future<Object?> getSessions(String patientId, {int limit = 20}) async =>
      contractExample('session_list_out');

  @override
  Future<Object?> getSession(String sessionId) async =>
      contractExample('session_detail');

  @override
  Future<void> saveSession(Map<String, Object?> body) async {}
}

DateTime _t(String time) => DateTime.parse(time);

/// The session in the contract's `POST /sessions` example, as the app
/// records it.
SessionRecord _contractRecord() => SessionRecord(
  sessionId: '3f0c6c2e-8a51-4a57-9d43-2b6f1c0e9a11',
  patientId: 'a1b2c3d4-0000-0000-0000-000000000001',
  startTime: _t('2026-12-10T10:00:00Z'),
  endTime: _t('2026-12-10T10:12:30Z'),
  plannedDuration: null,
  actualDuration: const Duration(seconds: 690),
  status: SessionStatus.endedEarly,
  modelVersion: 'smile-v1',
  shownPhotos: [
    ShownPhoto(
      memoryId: 'a1b2c3d4-0000-0000-0000-000000000101',
      displayOrder: 1,
      shownAt: _t('2026-12-10T10:00:05Z'),
      readings: [
        RecordedReaction(
          label: ReactionLabel.neutral,
          recordedAt: _t('2026-12-10T10:00:10Z'),
        ),
        RecordedReaction(
          label: ReactionLabel.positive,
          recordedAt: _t('2026-12-10T10:00:15Z'),
        ),
        RecordedReaction(
          label: ReactionLabel.positive,
          recordedAt: _t('2026-12-10T10:00:20Z'),
        ),
      ],
    ),
    ShownPhoto(
      memoryId: 'a1b2c3d4-0000-0000-0000-000000000102',
      displayOrder: 2,
      shownAt: _t('2026-12-10T10:04:10Z'),
    ),
  ],
);

void main() {
  test('the shape check itself catches a wrong shape', () {
    final example = contractExample('session_detail');
    final wrong = contractObject('session_detail')..remove('percent_positive');
    expect(
      () => expectContractShape(wrong, example),
      throwsA(isA<TestFailure>()),
    );
    final extra = contractObject('session_detail')..['planned_duration'] = 1;
    expect(
      () => expectContractShape(extra, example),
      throwsA(isA<TestFailure>()),
    );
    final oldCounts = contractObject('session_detail');
    (oldCounts['memories']! as List<Object?>)[0] = {
      ...(oldCounts['memories']! as List<Object?>)[0]! as Map<String, Object?>,
      'reaction': null,
      'positive_count': 1,
    };
    expect(
      () => expectContractShape(oldCounts, example),
      throwsA(isA<TestFailure>()),
    );
    expect(
      () =>
          expectContractShape(<Object?>[], contractExample('session_list_out')),
      throwsA(isA<TestFailure>()),
    );
  });

  group('the app reads every contract example', () {
    final api = _ContractExampleApi();

    test('PatientOut', () async {
      final patient = await PatientRepository(api).getPatient('any');
      expect(patient.id, 'a1b2c3d4-0000-0000-0000-000000000001');
      expect(patient.name, 'فاطمة أحمد');
      expect(patient.birthDate, DateTime(1948, 3, 15));
      expect(Patient.fromJson(contractObject('patient_out')), patient);
    });

    test(
      'SessionPhotosOut: in the server order, null manual_order kept',
      () async {
        final photos = await SessionRepository(api).getSessionPhotos('any');
        expect(photos.map((p) => p.memoryId), [
          'a1b2c3d4-0000-0000-0000-000000000101',
          'a1b2c3d4-0000-0000-0000-000000000102',
        ]);
        expect(photos.map((p) => p.manualOrder), [1, null]);
        expect(photos.first.description, 'يوم زواجنا، ١٩٧٢');
        expect(photos.last.imageUrl, 'http://192.168.1.20:8000/media/taif.jpg');
        expect(await PatientRepository(api).getMemoryBankSize('any'), 2);
      },
    );

    test('SessionListOut', () async {
      final sessions = await PatientRepository(api).getSessions('any');
      expect(sessions, hasLength(1));
      final session = sessions.single;
      expect(session.id, '3f0c6c2e-8a51-4a57-9d43-2b6f1c0e9a11');
      expect(session.startTime.toUtc(), DateTime.utc(2026, 12, 10, 10));
      expect(session.actualDuration, const Duration(seconds: 690));
      expect(session.status, SessionStatus.endedEarly);
      expect(session.photosShown, 2);
      expect(session.positiveCount, 1);
      expect(session.neutralCount, 0);
      expect(session.negativeCount, 0);
      expect(session.unknownCount, 0);
      expect(session.percentPositive, 100);
    });

    test('SessionDetail', () async {
      final example = contractObject('session_detail');
      final details = await PatientRepository(api).getSessionDetails('any');
      expect(details.summary.id, example['session_id']);
      expect(details.patientId, example['patient_id']);
      expect(details.endTime?.toUtc(), DateTime.utc(2026, 12, 10, 10, 12, 30));
      expect(details.summary.photosShown, 2);
      // The app's own percentage is the server's percent_positive.
      expect(details.summary.percentPositive, example['percent_positive']);
      expect(details.memories.map((m) => m.displayOrder), [1, 2]);
      expect(details.memories.map((m) => m.reaction), [
        ReactionLabel.positive,
        ReactionLabel.unknown,
      ]);
      expect(details.memories.map((m) => m.hasReaction), [true, false]);
      expect(
        details.memories.first.shownAt.toUtc(),
        DateTime.utc(2026, 12, 10, 10, 0, 5),
      );
      expect(details.memories.last.description, 'Trip to Taif');
    });

    test('ErrorResponse', () {
      final error = ApiException.fromJson(
        contractExample('error_response'),
        statusCode: 404,
      );
      expect(error.code, ApiException.patientNotFoundCode);
      expect(error.message, 'Patient not found');

      final validation = ApiException.fromJson(
        contractExample('error_response_validation'),
        statusCode: 422,
      );
      expect(validation.code, ApiException.validationErrorCode);
    });
  });

  group('POST /sessions body', () {
    test('is exactly the contract example', () {
      final body = _contractRecord().toJson();
      expect(body, contractObject('session_create'));
      expectContractShape(body, contractExample('session_create'));
    });

    test('has exactly the SessionCreate keys, at every level', () {
      // A full session from the mock run, with readings and without.
      final record = SessionRecord(
        sessionId: '3f0c6c2e-8a51-4a57-9d43-2b6f1c0e9a11',
        patientId: MockPatientApi.patientId,
        startTime: DateTime.utc(2026, 12, 10, 10),
        endTime: DateTime.utc(2026, 12, 10, 10, 15),
        plannedDuration: const Duration(minutes: 15),
        actualDuration: const Duration(minutes: 15),
        status: SessionStatus.completed,
        modelVersion: 'fake-v1',
        shownPhotos: [
          for (var i = 1; i <= 3; i++)
            ShownPhoto(
              memoryId: MockPatientApi.memoryId(i),
              displayOrder: i,
              shownAt: DateTime.utc(2026, 12, 10, 10, i),
              readings: [
                if (i != 2)
                  RecordedReaction(
                    label: ReactionLabel.unknown,
                    recordedAt: DateTime.utc(2026, 12, 10, 10, i, 30),
                  ),
              ],
            ),
        ],
      );
      final body = record.toJson();
      expectContractShape(body, contractExample('session_create'));
      expect(MockPatientApi.validateSessionCreate(body), isEmpty);
    });

    test('the mock backend accepts the contract example', () {
      expect(
        MockPatientApi.validateSessionCreate(contractObject('session_create')),
        isEmpty,
      );
    });
  });

  group('MockPatientApi answers in the contract shapes', () {
    late MockPatientApi api;
    const patientId = MockPatientApi.patientId;

    setUp(() => api = testApi());

    test('GET /patients/{id}', () async {
      expectContractShape(
        await api.getPatient(patientId),
        contractExample('patient_out'),
      );
    });

    test('GET /patients/{id}/session-photos uses the seed photos', () async {
      final json = await api.getSessionPhotos(patientId);
      expectContractShape(json, contractExample('session_photos_out'));
      final memories = (json! as Map)['memories']! as List<Object?>;
      expect(memories, hasLength(12));
      expect((memories.first! as Map)['memory_id'], MockPatientApi.memoryId(1));
      expect(
        (memories.last! as Map)['memory_id'],
        'a1b2c3d4-0000-0000-0000-000000000112',
      );
    });

    test('GET /patients/{id}/sessions, newest first', () async {
      final json = await api.getSessions(patientId);
      expectContractShape(json, contractExample('session_list_out'));
      final sessions = await PatientRepository(api).getSessions(patientId);
      final times = sessions.map((s) => s.startTime).toList();
      expect(times, [...times]..sort((a, b) => b.compareTo(a)));
    });

    test(
      'GET /sessions/{id} for every session, some with no reaction',
      () async {
        final list =
            (await api.getSessions(patientId))! as Map<String, Object?>;
        var nullReactions = 0;
        for (final card
            in (list['sessions']! as List<Object?>)
                .cast<Map<String, Object?>>()) {
          final detail =
              (await api.getSession(card['session_id'] as String))!
                  as Map<String, Object?>;
          expectContractShape(detail, contractExample('session_detail'));
          // The list card and the details agree.
          for (final key in card.keys) {
            expect(detail[key], card[key], reason: key);
          }
          nullReactions += (detail['memories']! as List)
              .where((m) => (m! as Map<String, Object?>)['reaction'] == null)
              .length;
        }
        expect(nullReactions, greaterThan(0));
      },
    );

    test(
      'POST /sessions then GET /sessions/{id} gives the contract detail',
      () async {
        final body = contractObject('session_create');
        await api.saveSession(body);
        // Sending it again saves nothing new (UC-13 A6).
        await api.saveSession(body);

        final detail =
            (await api.getSession(body['session_id']! as String))!
                as Map<String, Object?>;
        final example = contractObject('session_detail');
        expectContractShape(detail, example);
        for (final key in [
          'session_id',
          'patient_id',
          'start_time',
          'end_time',
          'actual_duration',
          'status',
          'photos_shown',
          'positive_count',
          'neutral_count',
          'negative_count',
          'unknown_count',
          'percent_positive',
        ]) {
          expect(detail[key], example[key], reason: key);
        }
        List<Object?> reactions(Map<String, Object?> json) => [
          for (final m
              in (json['memories']! as List<Object?>)
                  .cast<Map<String, Object?>>())
            m['reaction'],
        ];
        expect(reactions(detail), reactions(example));

        final sessions = await PatientRepository(api).getSessions(patientId);
        expect(sessions.where((s) => s.id == body['session_id']), hasLength(1));
      },
    );

    test('errors use the contract error codes and statuses', () async {
      Future<ApiException> failure(Future<Object?> Function() call) async {
        try {
          await call();
        } on ApiException catch (e) {
          return e;
        }
        fail('expected an ApiException');
      }

      const unknownId = '00000000-0000-4000-8000-00000000dead';
      var e = await failure(() => api.getPatient(unknownId));
      expect((e.code, e.statusCode), ('patient_not_found', 404));
      e = await failure(() => api.getPatient('12'));
      expect((e.code, e.statusCode), ('validation_error', 422));
      e = await failure(() => api.getSession(unknownId));
      expect((e.code, e.statusCode), ('session_not_found', 404));
      e = await failure(() => api.getSessions(patientId, limit: 101));
      expect((e.code, e.statusCode), ('validation_error', 422));

      final body = contractObject('session_create');
      final memories = (body['session_memories']! as List<Object?>)
          .cast<Map<String, Object?>>();
      memories.first['memory_id'] = unknownId;
      e = await failure(() => api.saveSession(body));
      expect((e.code, e.statusCode), ('memory_not_found', 422));
    });
  });

  group('MockPatientApi refuses a body the server would refuse', () {
    final cases = <String, void Function(Map<String, Object?> body)>{
      'an unknown top-level key': (b) => b['notes'] = 'hi',
      'a missing required key': (b) => b.remove('actual_duration'),
      'the old shown_memories name': (b) =>
          b['shown_memories'] = b.remove('session_memories'),
      'an unknown key in a memory': (b) => _memory(b, 0)['image'] = 'x',
      'a reactions list': (b) => _memory(b, 0)['reactions'] = <Object?>[],
      'an unknown key in a reaction': (b) =>
          (_memory(b, 0)['reaction']! as Map)['label'] = 'positive',
      'a reaction that is a list': (b) => _memory(b, 0)['reaction'] = [],
      'status in_progress': (b) => b['status'] = 'in_progress',
      'an unknown emotion': (b) =>
          (_memory(b, 0)['reaction']! as Map)['emotion_type'] = 'happy',
      'a time without a zone': (b) => b['start_time'] = '2026-12-10T10:00:00',
      'a time not in UTC with Z (stricter than the server)': (b) =>
          _memory(b, 0)['shown_at'] = '2026-12-10T13:00:05+03:00',
      'end_time not after start_time': (b) => b['end_time'] = b['start_time'],
      'a photo shown twice': (b) =>
          _memory(b, 1)['memory_id'] = _memory(b, 0)['memory_id'],
      'a display_order repeated': (b) => _memory(b, 1)['display_order'] = 1,
      'display_order 0': (b) => _memory(b, 0)['display_order'] = 0,
      'a session_id that is not a UUID': (b) => b['session_id'] = 's1',
      'a confidence_score over 1': (b) =>
          (_memory(b, 0)['reaction']! as Map)['confidence_score'] = 1.5,
    };

    for (final MapEntry(key: name, value: change) in cases.entries) {
      test(name, () async {
        final body = contractObject('session_create');
        change(body);
        expect(MockPatientApi.validateSessionCreate(body), isNotEmpty);
        await expectLater(
          testApi().saveSession(body),
          throwsA(
            isA<ApiException>()
                .having((e) => e.code, 'code', 'validation_error')
                .having((e) => e.statusCode, 'statusCode', 422),
          ),
        );
      });
    }
  });
}

Map<String, Object?> _memory(Map<String, Object?> body, int index) =>
    (body['session_memories']! as List)[index]! as Map<String, Object?>;
