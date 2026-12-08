/// Talks to the backend for patient data and returns the decoded JSON body,
/// exactly as the endpoint sends it.
///
/// The shapes are the backend's API contract, version 0.1.1
/// (`docs/API_CONTRACT.md` in the Remini-BE repo); it is the only source of
/// truth. `test/fixtures/contract/` holds a copy of its examples, and the
/// tests check the app's parsing and the mock against them.
///
/// This is the one place to swap: [MockPatientApi] for development and
/// tests, an HTTP version for the real server. Errors are thrown as
/// `ApiException` (the shared `{"error": {"code", "message"}}` shape).
abstract interface class PatientApi {
  /// `GET /patients/{patient_id}`: `{patient_id, name, birth_date}`.
  Future<Object?> getPatient(String patientId);

  /// `GET /patients/{patient_id}/session-photos`:
  /// `{patient_id, memories: [{memory_id, description, image_url,
  /// manual_order}]}`. Approved, not deleted memories, already in order:
  /// `manual_order` first, then photos without one (`null`), oldest first.
  Future<Object?> getSessionPhotos(String patientId);

  /// `GET /patients/{patient_id}/sessions?limit=20`:
  /// `{patient_id, sessions: [...]}`, finished sessions, newest first, with
  /// a count per reaction label.
  Future<Object?> getSessions(String patientId, {int limit = 20});

  /// `GET /sessions/{session_id}`: one session with its counts,
  /// `percent_positive` and every photo shown in `display_order`, each with
  /// one `reaction` object or `null` (card BE-06).
  Future<Object?> getSession(String sessionId);

  /// `POST /sessions`: saves one finished session with the photos shown and
  /// one reaction (or `null`) per photo (card BE-04). [body] is the
  /// contract's `SessionCreate` body; the server refuses any unknown field.
  Future<void> saveSession(Map<String, Object?> body);

  // `GET /me` (the signed-in caregiver) comes back in Sprint 2 with accounts.
  // The backend doesn't have it yet, so the app must not call it.
}
