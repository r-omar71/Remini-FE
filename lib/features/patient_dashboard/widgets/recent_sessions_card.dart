import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/widgets/session_row.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// "Recent sessions" title, Show all link and the list card.
class RecentSessionsSection extends StatelessWidget {
  const RecentSessionsSection({
    required this.sessions,
    required this.size,
    required this.onSessionTap,
    required this.onShowAll,
    super.key,
  });

  final List<SessionSummary> sessions;
  final ScreenSize size;
  final ValueChanged<SessionSummary> onSessionTap;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.dashboardRecentSessions,
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: onShowAll,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(48, 48),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.dashboardShowAll),
                  Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Card(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: size.isPhone ? 16 : 22,
              vertical: 4,
            ),
            child: sessions.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      l10n.dashboardNoSessions,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final (i, session) in sessions.indexed) ...[
                        if (i > 0) const Divider(),
                        SessionRow(
                          session: session,
                          size: size,
                          onTap: () => onSessionTap(session),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
