import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:remini/core/network/api_client.dart';
import 'package:remini/core/network/api_exception.dart';

/// A response whose body is [text] as UTF-8 bytes, with no charset in its
/// Content-Type unless [contentType] says so.
http.Response _bytes(
  String text,
  int status, {
  String contentType = 'application/json',
}) => http.Response.bytes(
  utf8.encode(text),
  status,
  headers: {'content-type': contentType},
);

TypeMatcher<ApiException> _apiError(String code, {int? status}) =>
    isA<ApiException>()
        .having((e) => e.code, 'code', code)
        .having((e) => e.statusCode, 'statusCode', status);

void main() {
  late http.Request request;

  ApiClient clientAnswering(
    http.Response Function(http.Request) answer, {
    String baseUrl = 'http://192.168.1.20:8000',
  }) => ApiClient(
    baseUrl: baseUrl,
    httpClient: MockClient((r) async {
      request = r;
      return answer(r);
    }),
  );

  group('requests', () {
    test('GET joins the base URL, path and query, and asks for JSON', () async {
      final client = clientAnswering((_) => _bytes('{}', 200));

      await client.get('/patients/p1/sessions', query: {'limit': '5'});

      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'http://192.168.1.20:8000/patients/p1/sessions?limit=5',
      );
      expect(request.headers['Accept'], 'application/json');
      expect(request.body, isEmpty);
    });

    test('a trailing slash on the base URL is ignored', () async {
      final client = clientAnswering(
        (_) => _bytes('{}', 200),
        baseUrl: 'http://127.0.0.1:8000/',
      );

      await client.get('/health');

      expect(request.url.toString(), 'http://127.0.0.1:8000/health');
    });

    test('POST sends the body as UTF-8 JSON', () async {
      final client = clientAnswering((_) => _bytes('{}', 201));

      await client.post('/sessions', {'description': 'يوم زواجنا', 'n': 1});

      expect(request.method, 'POST');
      expect(request.url.path, '/sessions');
      expect(request.headers['Content-Type'], 'application/json');
      expect(request.headers['Accept'], 'application/json');
      expect(jsonDecode(utf8.decode(request.bodyBytes)), {
        'description': 'يوم زواجنا',
        'n': 1,
      });
    });
  });

  group('answers', () {
    test('Arabic survives when the server leaves out the charset', () async {
      final client = clientAnswering(
        (_) => _bytes('{"name": "فاطمة أحمد"}', 200),
      );

      expect(await client.get('/patients/p1'), {'name': 'فاطمة أحمد'});
    });

    test('Arabic survives with an explicit charset too', () async {
      final client = clientAnswering(
        (_) => _bytes(
          '["يوم زواجنا، ١٩٧٢"]',
          200,
          contentType: 'application/json; charset=utf-8',
        ),
      );

      expect(await client.get('/x'), ['يوم زواجنا، ١٩٧٢']);
    });

    test('200 and 201 are both success', () async {
      for (final status in [200, 201]) {
        final client = clientAnswering(
          (_) => _bytes('{"session_id": "s1"}', status),
        );
        expect(await client.post('/sessions', const {}), {'session_id': 's1'});
      }
    });

    test('an empty body is null', () async {
      final client = clientAnswering((_) => http.Response('', 204));

      expect(await client.get('/x'), isNull);
    });
  });

  group('errors', () {
    test('an error body becomes ApiException with its code and status', () {
      final client = clientAnswering(
        (_) => _bytes(
          '{"error": {"code": "patient_not_found", "message": "Patient not found"}}',
          404,
        ),
      );

      expect(
        client.get('/patients/p1'),
        throwsA(
          _apiError(
            ApiException.patientNotFoundCode,
            status: 404,
          ).having((e) => e.message, 'message', 'Patient not found'),
        ),
      );
    });

    test('a JSON body without the error shape is unknown_error', () {
      final client = clientAnswering((_) => _bytes('{"detail": "x"}', 422));

      expect(
        client.get('/x'),
        throwsA(_apiError(ApiException.unknownCode, status: 422)),
      );
    });

    test('a 500 that is not JSON is unknown_error with the status', () {
      final client = clientAnswering(
        (_) => _bytes('Internal Server Error', 500, contentType: 'text/plain'),
      );

      expect(
        client.get('/x'),
        throwsA(_apiError(ApiException.unknownCode, status: 500)),
      );
    });

    test('a 200 that is not JSON is unknown_error', () {
      final client = clientAnswering(
        (_) => _bytes('<html></html>', 200, contentType: 'text/html'),
      );

      expect(
        client.get('/x'),
        throwsA(_apiError(ApiException.unknownCode, status: 200)),
      );
    });

    test('no connection (SocketException) is network_error', () {
      final client = clientAnswering(
        (_) => throw const SocketException('Connection refused'),
      );

      expect(client.get('/x'), throwsA(_apiError(ApiException.networkCode)));
    });

    test('a ClientException is network_error', () {
      final client = clientAnswering(
        (_) => throw http.ClientException('Connection closed'),
      );

      expect(
        client.post('/sessions', const {}),
        throwsA(_apiError(ApiException.networkCode)),
      );
    });

    test('no answer within the timeout is network_error', () async {
      final never = Completer<http.Response>();
      final client = ApiClient(
        baseUrl: 'http://192.168.1.20:8000',
        httpClient: MockClient((_) => never.future),
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        client.get('/x'),
        throwsA(_apiError(ApiException.networkCode)),
      );
    });
  });
}
