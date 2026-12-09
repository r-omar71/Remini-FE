import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:remini/core/network/api_client.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/repository/http_patient_api.dart';

const _base = 'http://192.168.1.20:8000';
const _patientId = 'a1b2c3d4-0000-0000-0000-000000000001';
const _sessionId = '3f0c6c2e-8a51-4a57-9d43-2b6f1c0e9a11';

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) answer;
  late HttpPatientApi api;

  setUp(() {
    requests = [];
    answer = (_) => http.Response.bytes(utf8.encode('{}'), 200);
    api = HttpPatientApi(
      ApiClient(
        baseUrl: _base,
        httpClient: MockClient((r) async {
          requests.add(r);
          return answer(r);
        }),
      ),
    );
  });

  tearDown(() => api.close());

  void answerJson(String json, {int status = 200}) => answer = (_) =>
      http.Response.bytes(
        utf8.encode(json),
        status,
        headers: {'content-type': 'application/json'},
      );

  http.Request only() {
    expect(requests, hasLength(1));
    return requests.single;
  }

  test('getPatient: GET /patients/{id}, body unchanged', () async {
    answerJson(
      '{"patient_id": "$_patientId", "name": "فاطمة أحمد", '
      '"birth_date": "1948-03-15"}',
    );

    final json = await api.getPatient(_patientId);

    final r = only();
    expect(r.method, 'GET');
    expect(r.url.toString(), '$_base/patients/$_patientId');
    expect(r.headers['Accept'], 'application/json');
    expect(json, {
      'patient_id': _patientId,
      'name': 'فاطمة أحمد',
      'birth_date': '1948-03-15',
    });
  });

  test('getSessionPhotos: GET /patients/{id}/session-photos', () async {
    answerJson('{"patient_id": "$_patientId", "memories": []}');

    final json = await api.getSessionPhotos(_patientId);

    final r = only();
    expect(r.method, 'GET');
    expect(r.url.toString(), '$_base/patients/$_patientId/session-photos');
    expect(json, {'patient_id': _patientId, 'memories': <Object?>[]});
  });

  test('getSessions: GET /patients/{id}/sessions?limit=N', () async {
    answerJson('{"patient_id": "$_patientId", "sessions": []}');

    await api.getSessions(_patientId, limit: 100);

    final r = only();
    expect(r.method, 'GET');
    expect(r.url.path, '/patients/$_patientId/sessions');
    expect(r.url.queryParameters, {'limit': '100'});
  });

  test('getSessions: limit defaults to 20', () async {
    await api.getSessions(_patientId);

    expect(only().url.queryParameters, {'limit': '20'});
  });

  test('getSession: GET /sessions/{id}', () async {
    answerJson('{"session_id": "$_sessionId"}');

    final json = await api.getSession(_sessionId);

    final r = only();
    expect(r.method, 'GET');
    expect(r.url.toString(), '$_base/sessions/$_sessionId');
    expect(json, {'session_id': _sessionId});
  });

  test('path parameters are URL-encoded', () async {
    await api.getPatient('a/b c?');

    expect(only().url.toString(), '$_base/patients/a%2Fb%20c%3F');
  });

  group('saveSession', () {
    const body = <String, Object?>{
      'session_id': _sessionId,
      'patient_id': _patientId,
      'status': 'ended_early',
      'session_memories': [
        {'memory_id': 'm1', 'display_order': 1, 'reaction': null},
      ],
    };

    test('POST /sessions with the body as JSON', () async {
      answerJson('{"session_id": "$_sessionId"}', status: 201);

      await api.saveSession(body);

      final r = only();
      expect(r.method, 'POST');
      expect(r.url.toString(), '$_base/sessions');
      expect(r.headers['Content-Type'], 'application/json');
      expect(jsonDecode(utf8.decode(r.bodyBytes)), body);
    });

    test('200 (already saved) is success too', () async {
      answerJson('{"session_id": "$_sessionId"}');

      await expectLater(api.saveSession(body), completes);
    });

    test('an error is thrown as ApiException', () {
      answerJson(
        '{"error": {"code": "session_conflict", "message": "x"}}',
        status: 409,
      );

      expect(
        api.saveSession(body),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'session_conflict')
              .having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });
  });

  test('a 404 becomes patient_not_found', () {
    answerJson(
      '{"error": {"code": "patient_not_found", "message": "Patient not found"}}',
      status: 404,
    );

    expect(
      api.getPatient(_patientId),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.patientNotFoundCode,
        ),
      ),
    );
  });
}
