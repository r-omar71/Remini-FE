import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The app language. `null` means "follow the device language".
///
/// Arabic switches the whole layout to right-to-left automatically, because
/// MaterialApp sets the text direction from the locale.
class LocaleCubit extends Cubit<Locale?> {
  LocaleCubit({Locale? initial}) : super(initial);

  static const english = Locale('en');
  static const arabic = Locale('ar');

  /// Switches between English and Arabic. [current] is the language on
  /// screen now (the device language when nothing was picked yet).
  void toggle(Locale current) =>
      emit(current.languageCode == 'ar' ? english : arabic);

  void select(Locale locale) => emit(locale);
}
