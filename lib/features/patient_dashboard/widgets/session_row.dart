import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/features/patient_dashboard/widgets/reaction_ring.dart';
import 'package:remini/features/patient_dashboard/widgets/reaction_stack_bar.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// One row of "Recent sessions". Tapping it opens the session details.
class SessionRow extends StatelessWidget {
  const SessionRow({
    required this.session,
    required this.size,
    required this.onTap,
    super.key,
  });

  final SessionSummary session;
  final ScreenSize size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = DashboardFormat(context);
    final theme = Theme.of(context);
    final minutes = (session.actualDuration.inSeconds / 60).round();
    final timeLine = [
      format.time(session.startTime),
      l10n.dashboardDurationMinutes(minutes),
      if (session.status == SessionStatus.endedEarly) l10n.dashboardEndedEarly,
    ].join(' · ');
    final summary = l10n.dashboardReactionSummary(
      session.positiveCount,
      session.neutralCount,
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          format.fullDate(session.startTime),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 3),
        Text(timeLine, style: theme.textTheme.bodySmall),
        if (size.isPhone) ...[
          const SizedBox(height: 2),
          Text(summary, style: theme.textTheme.bodySmall),
        ],
      ],
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: size.isPhone ? 14 : 16),
        child: Row(
          children: [
            ReactionRing(
              percent: session.percentPositive,
              size: size.isPhone ? 42 : 46,
            ),
            SizedBox(width: size.isPhone ? 14 : 20),
            Expanded(child: titleBlock),
            // Fixed slot, so the bars line up from row to row.
            SizedBox(
              width: size.isPhone ? null : 104,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _PhotosBadge(count: session.photosShown),
              ),
            ),
            if (!size.isPhone) ...[
              SizedBox(width: size == ScreenSize.tabletLandscape ? 24 : 8),
              SizedBox(
                width: size == ScreenSize.tabletLandscape ? 170 : 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReactionStackBar(
                      positive: session.positiveCount,
                      neutral: session.neutralCount,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 10),
            Icon(Icons.chevron_right_rounded, color: AppColors.faintText),
          ],
        ),
      ),
    );
  }
}

class _PhotosBadge extends StatelessWidget {
  const _PhotosBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: const ShapeDecoration(
        color: AppColors.lilac,
        shape: StadiumBorder(),
      ),
      child: Text(
        AppLocalizations.of(context).dashboardPhotos(count),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
