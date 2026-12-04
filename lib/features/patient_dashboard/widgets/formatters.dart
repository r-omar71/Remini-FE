import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Dates and times in the app's language. Western digits in Arabic too,
/// as in the Arabic designs.
class DashboardFormat {
  DashboardFormat(BuildContext context)
    : _locale = Localizations.localeOf(context).toLanguageTag();

  final String _locale;

  DateFormat _f(String pattern) =>
      DateFormat(pattern, _locale)..useNativeDigits = false;

  /// "Thu, 12 Feb 2027"
  String fullDate(DateTime date) => _f('EEE, d MMM y').format(date);

  /// "Thu, 12 Feb"
  String shortDate(DateTime date) => _f('EEE, d MMM').format(date);

  /// "12 Feb"
  String axisDate(DateTime date) => _f('d MMM').format(date);

  /// "10:30 AM"
  String time(DateTime date) =>
      (DateFormat.jm(_locale)..useNativeDigits = false).format(date);
}

/// Wraps text the user typed (names, descriptions) so it keeps its own
/// direction inside a sentence: an English name doesn't jumble an Arabic line,
/// and the other way round.
String isolateTyped(String text) => '\u2068$text\u2069';
