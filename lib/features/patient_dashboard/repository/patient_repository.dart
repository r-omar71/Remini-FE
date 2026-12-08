import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/patient.dart';
import 'package:remini/features/patient_dashboard/models/session_details.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';

/// Turns the backend's JSON into the app's models. Screens and blocs use
/// this, never [PatientApi] directly.
class PatientRepository {
  const PatientRepository(this._api);

  final PatientApi _api;

  Future<Patient> getPatient(String patientId) async =>
      readJson(await _api.getPatient(patientId), Patient.fromJson);

  /// How many approved photos the patient has in the memory bank: the
  /// `memories` of `GET /patients/{id}/session-photos`.
  Future<int> getMemoryBankSize(String patientId) async => readJson(
    await _api.getSessionPhotos(patientId),
    (json) => (json['memories']! as List<Object?>).length,
  );

  /// Finished sessions, newest first, in the order the server sends them.
  Future<List<SessionSummary>> getSessions(
    String patientId, {
    int limit = 20,
  }) async => readJson(
    await _api.getSessions(patientId, limit: limit),
    (json) => [
      for (final item in json['sessions']! as List<Object?>)
        SessionSummary.fromJson(item! as Map<String, Object?>),
    ],
  );

  /// One session with every photo shown, in order.
  Future<SessionDetails> getSessionDetails(String sessionId) async =>
      readJson(await _api.getSession(sessionId), SessionDetails.fromJson);
}

/// Reads a response body that should be a JSON object with [read]. A body
/// of the wrong shape becomes an [ApiException] with
/// [ApiException.unknownCode], so screens show their usual error instead of
/// crashing.
T readJson<T>(Object? json, T Function(Map<String, Object?> json) read) {
  if (json is! Map<String, Object?>) {
    throw const ApiException(code: ApiException.unknownCode);
  }
  try {
    return read(json);
  } on TypeError catch (e) {
    throw ApiException(code: ApiException.unknownCode, message: '$e');
  } on FormatException catch (e) {
    throw ApiException(code: ApiException.unknownCode, message: '$e');
  }
}
