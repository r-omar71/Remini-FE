import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/app/locale_cubit.dart';
import 'package:remini/app/router.dart';
import 'package:remini/core/theme/app_theme.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';
import 'package:remini/features/splash/view/splash_gate.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

class ReminiApp extends StatefulWidget {
  const ReminiApp({
    required this.patientRepository,
    required this.sessionRepository,
    required this.cameraService,
    this.locale,
    this.showSplash = true,
    super.key,
  });

  final PatientRepository patientRepository;
  final SessionRepository sessionRepository;
  final CameraService cameraService;

  /// Starting language; `null` follows the device.
  final Locale? locale;

  /// Plays the launch animation over the first screen.
  final bool showSplash;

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
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: widget.patientRepository),
        RepositoryProvider.value(value: widget.sessionRepository),
        RepositoryProvider.value(value: widget.cameraService),
      ],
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
            builder: widget.showSplash
                ? (context, child) => SplashGate(child: child!)
                : null,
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
