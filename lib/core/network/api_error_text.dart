import 'package:remini/core/network/api_exception.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Turns a backend error code into a sentence in the app's language.
/// The backend's own `message` is English for developers and never shown.
extension ApiErrorText on AppLocalizations {
  String apiError(String? code) => switch (code) {
    ApiException.patientNotFoundCode => errorPatientNotFound,
    ApiException.sessionNotFoundCode => errorSessionNotFound,
    ApiException.networkCode => errorNetwork,
    // Only POST /sessions sends these (the run session screen shows its own
    // "couldn't save" line with Try again), and the caregiver can't fix any
    // of them, so they get the general message. So does any code the app
    // doesn't know yet (`not_found`, `internal_error` ...).
    ApiException.validationErrorCode ||
    ApiException.memoryNotFoundCode ||
    ApiException.memoryNotApprovedCode ||
    ApiException.sessionConflictCode ||
    ApiException.payloadTooLargeCode ||
    _ => errorUnknown,
  };
}
