import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';

/// Sends JSON requests to the backend and returns the decoded JSON body.
///
/// The only file that imports `package:http`; everything else uses this
/// class (or a feature's API class built on it).
///
/// - Bodies are JSON in UTF-8 both ways. Responses are decoded from their
///   bytes as UTF-8 whatever their `Content-Type` says, so Arabic text
///   survives even when the server leaves out `charset`.
/// - Any 2xx status is success (`POST /sessions` answers 201 when it saves
///   and 200 when the session was already saved).
/// - Every failure is thrown as an [ApiException]: the backend's error body
///   for a non-2xx status, [ApiException.unknownCode] when that body isn't
///   JSON, and [ApiException.networkCode] when the server can't be reached
///   or doesn't answer within [timeout].
class ApiClient {
  /// [baseUrl] is the server's address, for example `http://192.168.1.20:8000`.
  /// Pass [httpClient] in tests (`MockClient` from `package:http/testing.dart`).
  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = AppConfig.requestTimeout,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _http = httpClient ?? http.Client();

  final String _baseUrl;
  final http.Client _http;

  /// How long one request may take, from sending it to the last byte of the
  /// answer.
  final Duration timeout;

  static const _accept = {'Accept': 'application/json'};
  static const _sendJson = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  /// `GET {baseUrl}{path}`. [path] starts with `/` and its parameters must
  /// already be URL-encoded (see [Uri.encodeComponent]).
  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send(() => _http.get(_uri(path, query), headers: _accept));

  /// `POST {baseUrl}{path}` with [body] encoded as JSON.
  Future<Object?> post(String path, Object? body) => _send(
    () => _http.post(
      _uri(path, null),
      headers: _sendJson,
      // Bytes, so `http` doesn't add its own charset to Content-Type.
      body: utf8.encode(jsonEncode(body)),
    ),
  );

  /// Closes the connections. The client can't be used afterwards.
  void close() => _http.close();

  Uri _uri(String path, Map<String, String>? query) {
    final uri = Uri.parse('$_baseUrl$path');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<Object?> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException catch (e) {
      throw ApiException(
        code: ApiException.networkCode,
        message: 'No answer within $timeout: $e',
      );
    } on http.ClientException catch (e) {
      throw ApiException(code: ApiException.networkCode, message: '$e');
    } on IOException catch (e) {
      // SocketException, HandshakeException, ...
      throw ApiException(code: ApiException.networkCode, message: '$e');
    }

    final status = response.statusCode;
    final Object? json;
    try {
      json = _decode(response.bodyBytes);
    } on FormatException {
      throw ApiException(
        code: ApiException.unknownCode,
        message: 'The answer is not JSON (HTTP $status)',
        statusCode: status,
      );
    }

    if (status < 200 || status > 299) {
      throw ApiException.fromJson(json, statusCode: status);
    }
    return json;
  }

  static Object? _decode(List<int> bytes) =>
      bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes));
}
