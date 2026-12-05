import 'package:remini/core/network/api_exception.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Turns a backend error code into a sentence in the app's language.
/// The backend's own `message` is English for developers and never shown.
extension ApiErrorText on AppLocalizations {
  String apiError(String? code) => switch (code) {
    ApiException.patientNotFoundCode => errorPatientNotFound,
    ApiException.sessionNotFoundCode => errorSessionNotFound,
    ApiException.networkCode => errorNetwork,
    _ => errorUnknown,
  };
}
