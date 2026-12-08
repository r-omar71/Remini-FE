import 'package:remini/core/network/api_client.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';

/// The real backend: calls the endpoints in docs/API_CONTRACT.md and returns
/// each decoded JSON body unchanged. Parsing stays in the repositories, the
/// same code that reads `MockPatientApi`'s answers.
///
/// Errors are thrown by [ApiClient] as `ApiException`.
class HttpPatientApi implements PatientApi {
  HttpPatientApi(this._client);

  final ApiClient _client;

  @override
  Future<Object?> getPatient(String patientId) =>
      _client.get('/patients/${_segment(patientId)}');

  @override
  Future<Object?> getSessionPhotos(String patientId) =>
      _client.get('/patients/${_segment(patientId)}/session-photos');

  @override
  Future<Object?> getSessions(String patientId, {int limit = 20}) =>
      _client.get(
        '/patients/${_segment(patientId)}/sessions',
        query: {'limit': '$limit'},
      );

  @override
  Future<Object?> getSession(String sessionId) =>
      _client.get('/sessions/${_segment(sessionId)}');

  @override
  Future<void> saveSession(Map<String, Object?> body) async {
    // 201 when saved, 200 when this session_id was already saved: both fine.
    await _client.post('/sessions', body);
  }

  // TODO(sprint-2): remove; /me is removed from PatientApi on feat/connect-contract
  @override
  Future<Object?> getCurrentUser() async =>
      throw const ApiException(code: ApiException.unknownCode);

  /// Closes the connections. Not usable afterwards.
  void close() => _client.close();

  static String _segment(String value) => Uri.encodeComponent(value);
}
