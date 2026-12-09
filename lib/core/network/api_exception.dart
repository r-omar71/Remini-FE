/// An error from the backend, in the shared error shape:
///
/// ```json
/// { "error": { "code": "patient_not_found", "message": "Patient not found" } }
/// ```
///
/// A `validation_error` also has `fields` (the wrong fields); the app only
/// needs the code.
///
/// [code] is what the app uses (it is translated on screen). [message] is
/// English for developers and logs only, never shown to users.
class ApiException implements Exception {
  const ApiException({required this.code, this.message, this.statusCode});

  /// Reads the backend's error body. Anything unexpected becomes
  /// [unknownCode], so the app can always show something.
  factory ApiException.fromJson(Object? json, {int? statusCode}) {
    if (json case {'error': {'code': final String code}}) {
      final error = (json as Map<String, Object?>)['error']! as Map;
      return ApiException(
        code: code,
        message: error['message'] as String?,
        statusCode: statusCode,
      );
    }
    return ApiException(code: unknownCode, statusCode: statusCode);
  }

  /// No connection or timeout: made by the app, not the backend.
  static const String networkCode = 'network_error';
  static const String unknownCode = 'unknown_error';
  static const String patientNotFoundCode = 'patient_not_found';
  static const String sessionNotFoundCode = 'session_not_found';

  // The rest of the backend's codes (API contract 0.1.1). They have no text
  // of their own: the app shows its general error for them.
  static const String validationErrorCode = 'validation_error';
  static const String memoryNotFoundCode = 'memory_not_found';
  static const String memoryNotApprovedCode = 'memory_not_approved';
  static const String sessionConflictCode = 'session_conflict';
  static const String payloadTooLargeCode = 'payload_too_large';

  final String code;
  final String? message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode, $code: $message)';
}
