import 'package:material_ui/material_ui.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Placeholder for session details (screen 1b), opened from a session row.
class SessionDetailsPage extends StatelessWidget {
  const SessionDetailsPage({required this.sessionId, super.key});

  static const idParam = 'sessionId';
  static const routePath = '/sessions/:$idParam';

  static String pathFor(String sessionId) => '/sessions/$sessionId';

  final String sessionId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.sessionDetailsTitle),
        backgroundColor: AppColors.pageBackground,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            l10n.sessionDetailsPlaceholder,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }
}
