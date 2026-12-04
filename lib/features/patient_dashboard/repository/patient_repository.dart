import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/caregiver.dart';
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
      Patient.fromJson(_object(await _api.getPatient(patientId)));

  /// How many approved photos the patient has in the memory bank.
  Future<int> getMemoryBankSize(String patientId) async =>
      _list(await _api.getSessionPhotos(patientId)).length;

  /// Finished sessions, newest first.
  Future<List<SessionSummary>> getSessions(
    String patientId, {
    int limit = 20,
  }) async {
    final list = _list(await _api.getSessions(patientId, limit: limit));
    return [for (final item in list) SessionSummary.fromJson(_object(item))]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
  }

  /// One session with every photo shown, in order.
  Future<SessionDetails> getSessionDetails(String sessionId) async =>
      SessionDetails.fromJson(_object(await _api.getSession(sessionId)));

  Future<Caregiver> getCurrentCaregiver() async =>
      Caregiver.fromJson(_object(await _api.getCurrentUser()));

  static Map<String, Object?> _object(Object? json) => switch (json) {
    final Map<String, Object?> map => map,
    _ => throw const ApiException(code: ApiException.unknownCode),
  };

  static List<Object?> _list(Object? json) => switch (json) {
    final List<Object?> list => list,
    _ => throw const ApiException(code: ApiException.unknownCode),
  };
}
