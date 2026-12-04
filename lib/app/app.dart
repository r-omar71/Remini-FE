import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/app/locale_cubit.dart';
import 'package:remini/app/router.dart';
import 'package:remini/core/theme/app_theme.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

class ReminiApp extends StatefulWidget {
  const ReminiApp({required this.patientRepository, this.locale, super.key});

  final PatientRepository patientRepository;

  /// Starting language; `null` follows the device.
  final Locale? locale;

  @override
  State<ReminiApp> createState() => _ReminiAppState();
}

class _ReminiAppState extends State<ReminiApp> {
  // Created once, so hot reload doesn't reset navigation.
  late final GoRouter _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: widget.patientRepository,
      child: BlocProvider(
        create: (_) => LocaleCubit(initial: widget.locale),
        child: BlocBuilder<LocaleCubit, Locale?>(
          builder: (context, locale) => MaterialApp.router(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            // The designs are light only, so the app stays light.
            theme: AppTheme.light(),
            themeMode: ThemeMode.light,
            routerConfig: _router,
            // null = the device language decides English or Arabic. Arabic
            // switches the whole layout to right-to-left automatically.
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
  }
}
