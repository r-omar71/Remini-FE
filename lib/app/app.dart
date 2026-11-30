import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/app/router.dart';
import 'package:remini/core/theme/app_theme.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

class ReminiApp extends StatefulWidget {
  const ReminiApp({super.key});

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
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: _router,
      // The device language decides English or Arabic; Arabic switches the
      // whole layout to right-to-left automatically.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
