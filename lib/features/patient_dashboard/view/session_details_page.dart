import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/widgets/fade_slide_in.dart';
import 'package:remini/core/widgets/load_error_view.dart';
import 'package:remini/features/patient_dashboard/bloc/session_details_bloc.dart';
import 'package:remini/features/patient_dashboard/models/session_details.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/patient_dashboard/widgets/dashboard_header.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/features/patient_dashboard/widgets/reaction_stack_bar.dart';
import 'package:remini/features/patient_dashboard/widgets/session_memory_row.dart';
import 'package:remini/features/patient_dashboard/widgets/session_stat_card.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// One session: totals, and the reaction to each photo in the order shown
/// (screen 1b). Opened from a session row.
class SessionDetailsPage extends StatelessWidget {
  const SessionDetailsPage({required this.sessionId, super.key});

  static const idParam = 'sessionId';
  static const routePath = '/sessions/:$idParam';

  static String pathFor(String sessionId) => '/sessions/$sessionId';

  final String sessionId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SessionDetailsBloc(
        context.read<PatientRepository>(),
        sessionId: sessionId,
      )..add(const SessionDetailsStarted()),
      child: const SessionDetailsView(),
    );
  }
}

class SessionDetailsView extends StatelessWidget {
  const SessionDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SessionDetailsBloc, SessionDetailsState>(
          builder: (context, state) => switch (state.status) {
            SessionDetailsStatus.success => _SessionDetails(
              details: state.details!,
              patientName: state.patient!.name,
            ),
            SessionDetailsStatus.failure => LoadErrorView(
              title: AppLocalizations.of(context).sessionDetailsLoadError,
              errorCode: state.errorCode,
              onRetry: () => context.read<SessionDetailsBloc>().add(
                const SessionDetailsStarted(),
              ),
            ),
            SessionDetailsStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
          },
        ),
      ),
    );
  }
}

class _SessionDetails extends StatelessWidget {
  const _SessionDetails({required this.details, required this.patientName});

  final SessionDetails details;
  final String patientName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final format = DashboardFormat(context);
    final session = details.summary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = ScreenSize.fromWidth(constraints.maxWidth);
        final gap = size.isPhone ? 12.0 : 16.0;
        Widget step(int i, Widget child) => FadeSlideIn(
          delay: Duration(milliseconds: 60 * i),
          child: child,
        );

        final stats = [
          SessionStatCard(
            value: (session.actualDuration.inSeconds / 60).round(),
            unit: l10n.allSessionsMinutesUnit,
            label: l10n.sessionDetailsDuration,
          ),
          SessionStatCard(
            value: session.photosShown,
            label: l10n.sessionDetailsMemoriesShown,
          ),
          SessionStatCard(
            value: session.positiveCount,
            unit: '· ${session.percentPositive}%',
            label: l10n.allSessionsPositive,
            style: StatCardStyle.positive,
          ),
          SessionStatCard(
            value: session.neutralCount,
            unit: '· ${session.percentNeutral}%',
            label: l10n.allSessionsNeutral,
            style: StatCardStyle.neutral,
          ),
        ];

        final Widget statsBlock = size == ScreenSize.tabletLandscape
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, card) in stats.indexed) ...[
                      if (i > 0) SizedBox(width: gap),
                      Expanded(child: step(i + 1, card)),
                    ],
                  ],
                ),
              )
            : Column(
                children: [
                  for (final (r, row) in [
                    stats.sublist(0, 2),
                    stats.sublist(2),
                  ].indexed) ...[
                    if (r > 0) SizedBox(height: gap),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: step(r * 2 + 1, row[0])),
                          SizedBox(width: gap),
                          Expanded(child: step(r * 2 + 2, row[1])),
                        ],
                      ),
                    ),
                  ],
                ],
              );

        // "Reaction to each memory" with the count on the same line, and
        // "In the order shown" in grey under it.
        final listHeader = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    l10n.sessionDetailsListTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  l10n.sessionDetailsMemoryCount(details.memories.length),
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              l10n.sessionDetailsListSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 13,
                color: AppColors.mutedText,
              ),
            ),
          ],
        );

        final list = Card(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: size.isPhone ? 14 : 22,
              vertical: 6,
            ),
            child: Column(
              children: [
                for (final (i, memory) in details.memories.indexed) ...[
                  if (i > 0) const Divider(),
                  SessionMemoryRow(memory: memory, size: size),
                ],
              ],
            ),
          ),
        );

        final subtitle = [
          // As typed, never translated; isolated so it doesn't jumble an
          // Arabic line.
          isolateTyped(patientName),
          format.time(session.startTime),
          if (session.status == SessionStatus.endedEarly)
            l10n.dashboardEndedEarly,
        ].join(' · ');

        final header = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleIconButton(
              // Flips to point right in Arabic.
              icon: Icons.chevron_left_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    format.fullDate(session.startTime),
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontSize: size.isPhone ? 26 : 30,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: size.pagePadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fixed header, like the other screens.
                  Padding(
                    padding: EdgeInsets.only(
                      top: size.isPhone ? 16 : 28,
                      bottom: size.isPhone ? 16 : 20,
                    ),
                    child: step(0, header),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          statsBlock,
                          SizedBox(height: size.isPhone ? 16 : 20),
                          step(
                            5,
                            ReactionStackBar(
                              positive: session.positiveCount,
                              neutral: session.neutralCount,
                              height: 8,
                            ),
                          ),
                          SizedBox(height: size.isPhone ? 20 : 26),
                          step(6, listHeader),
                          const SizedBox(height: 12),
                          step(7, list),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
