/// Talks to the backend for patient data and returns the decoded JSON body,
/// exactly as the endpoint sends it.
///
/// This is the one place to swap when the backend is ready:
/// [MockPatientApi] today, an HTTP version later. Errors are thrown as
/// `ApiException` (the shared `{"error": {"code", "message"}}` shape).
abstract interface class PatientApi {
  /// `GET /patients/{patient_id}`
  Future<Object?> getPatient(String patientId);

  /// `GET /patients/{patient_id}/session-photos`: approved, not deleted
  /// memories in `manual_order`.
  Future<Object?> getSessionPhotos(String patientId);

  /// `GET /patients/{patient_id}/sessions?limit=20`: finished sessions,
  /// newest first, with a count per reaction label.
  Future<Object?> getSessions(String patientId, {int limit = 20});

  /// `GET /sessions/{session_id}`: one session with every photo shown, in
  /// order, and its reaction (card BE-06).
  Future<Object?> getSession(String sessionId);

  /// `POST /sessions`: saves one finished session with the photos shown and
  /// their reactions (card BE-04). [body] is the contract's JSON body.
  Future<void> saveSession(Map<String, Object?> body);

  // `GET /me` (the signed-in caregiver) comes back in Sprint 2 with accounts.
  // The backend doesn't have it yet, so the app must not call it.
}
