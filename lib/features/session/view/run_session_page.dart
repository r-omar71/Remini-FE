import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Placeholder for the run-session screen (next task).
///
/// The route wraps this page in `LandscapeOnly` (see `app/router.dart`), so
/// it is always landscape while every other screen turns freely. Keep that
/// wrapper when the real screen replaces this one.
class RunSessionPage extends StatelessWidget {
  const RunSessionPage({super.key});

  static const routePath = '/session/run';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.runSessionTitle),
        backgroundColor: AppColors.pageBackground,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            l10n.runSessionPlaceholder,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }
}
