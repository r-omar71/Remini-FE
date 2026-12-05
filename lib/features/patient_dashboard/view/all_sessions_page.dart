import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/widgets/fade_slide_in.dart';
import 'package:remini/core/widgets/load_error_view.dart';
import 'package:remini/features/patient_dashboard/bloc/all_sessions_bloc.dart';
import 'package:remini/features/patient_dashboard/models/sessions_filter.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/patient_dashboard/view/session_details_page.dart';
import 'package:remini/features/patient_dashboard/widgets/dashboard_header.dart';
import 'package:remini/features/patient_dashboard/widgets/formatters.dart';
import 'package:remini/features/patient_dashboard/widgets/period_menu.dart';
import 'package:remini/features/patient_dashboard/widgets/session_month_group.dart';
import 'package:remini/features/patient_dashboard/widgets/session_stat_card.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Every session of the patient, grouped by month, with totals (screen 1e).
/// Opened from "Show all" on the dashboard.
class AllSessionsPage extends StatelessWidget {
  const AllSessionsPage({super.key});

  static const routePath = '/sessions';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AllSessionsBloc(context.read<PatientRepository>())
            ..add(const AllSessionsStarted()),
      child: const AllSessionsView(),
    );
  }
}

class AllSessionsView extends StatelessWidget {
  const AllSessionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<AllSessionsBloc, AllSessionsState>(
          builder: (context, state) => switch (state.status) {
            AllSessionsStatus.loading when state.patient == null =>
              const Center(child: CircularProgressIndicator()),
            AllSessionsStatus.failure => LoadErrorView(
              title: AppLocalizations.of(context).allSessionsLoadError,
              errorCode: state.errorCode,
              onRetry: () => context.read<AllSessionsBloc>().add(
                const AllSessionsStarted(),
              ),
            ),
            _ => _AllSessions(state: state),
          },
        ),
      ),
    );
  }
}

class _AllSessions extends StatelessWidget {
  const _AllSessions({required this.state});

  final AllSessionsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessions = state.visibleSessions(DateTime.now());
    final totals = SessionTotals(sessions);
    final months = groupByMonth(sessions);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = ScreenSize.fromWidth(constraints.maxWidth);
        final gap = size.isPhone ? 12.0 : 14.0;
        final sidePadding = EdgeInsets.symmetric(horizontal: size.pagePadding);
        const maxWidth = BoxConstraints(maxWidth: 1280);

        final stats = [
          SessionStatCard(value: totals.count, label: l10n.allSessionsDone),
          SessionStatCard(
            value: totals.minutes,
            unit: l10n.allSessionsMinutesUnit,
            label: l10n.allSessionsTotalTime,
          ),
          SessionStatCard(
            value: totals.percentPositive,
            unit: '%',
            label: l10n.allSessionsPositive,
            detail: l10n.allSessionsReactionCount(
              totals.positive,
              totals.readReactions,
            ),
            style: StatCardStyle.positive,
          ),
          SessionStatCard(
            value: totals.percentNeutral,
            unit: '%',
            label: l10n.allSessionsNeutral,
            detail: l10n.allSessionsReactionCount(
              totals.neutral,
              totals.readReactions,
            ),
            style: StatCardStyle.neutral,
          ),
        ];

        Widget step(int i, Widget child) => FadeSlideIn(
          delay: Duration(milliseconds: 60 * i),
          child: child,
        );

        final monthList = months.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  l10n.allSessionsEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.mutedText),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in months)
                    SessionMonthGroup(
                      // A new key per filter replays the row animations.
                      key: ValueKey((state.filter, group.month)),
                      group: group,
                      size: size,
                      onSessionTap: (session) =>
                          context.push(SessionDetailsPage.pathFor(session.id)),
                    ),
                ],
              );
        // On landscape tablets the period menu sits in the header; elsewhere
        // it sits right above the list it filters.
        final periodMenu = PeriodMenu<SessionsFilter>(
          value: state.filter,
          options: SessionsFilter.values,
          labelOf: (option) => switch (option.days) {
            null => l10n.allSessionsAllTime,
            final days => l10n.dashboardChartRange(days),
          },
          onChanged: (filter) => context.read<AllSessionsBloc>().add(
            AllSessionsFilterChanged(filter),
          ),
        );
        final filter = Align(
          alignment: AlignmentDirectional.centerEnd,
          child: periodMenu,
        );

        final listCard = Card(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              size.isPhone ? 16 : 22,
              0,
              size.isPhone ? 16 : 22,
              8,
            ),
            child: monthList,
          ),
        );

        final Widget body = switch (size) {
          // Totals stay on the start side; only the list scrolls.
          ScreenSize.tabletLandscape => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 340,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, card) in stats.indexed) ...[
                        if (i > 0) SizedBox(height: gap),
                        step(i + 1, card),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: step(2, listCard),
                ),
              ),
            ],
          ),
          _ => SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in [stats.sublist(0, 2), stats.sublist(2)]) ...[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: step(1, row[0])),
                        SizedBox(width: gap),
                        Expanded(child: step(2, row[1])),
                      ],
                    ),
                  ),
                  SizedBox(height: gap),
                ],
                step(3, filter),
                SizedBox(height: gap),
                step(3, listCard),
              ],
            ),
          ),
        };

        return Padding(
          padding: sidePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: maxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fixed header, like the dashboard.
                  Padding(
                    padding: EdgeInsets.only(
                      top: size.isPhone ? 16 : 28,
                      bottom: size.isPhone ? 16 : 20,
                    ),
                    child: step(
                      0,
                      _Header(
                        state: state,
                        size: size,
                        filter: size == ScreenSize.tabletLandscape
                            ? periodMenu
                            : null,
                      ),
                    ),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.size, this.filter});

  final AllSessionsState state;
  final ScreenSize size;

  /// The period menu, shown at the end of the header on landscape tablets.
  final Widget? filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = state.visibleSessions(DateTime.now()).length;
    final subtitle = [
      // As typed, never translated. Isolated so an English name doesn't
      // jumble the order of an Arabic line (and the other way round).
      isolateTyped(state.patient!.name),
      l10n.allSessionsCount(count),
    ].join(' · ');

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.allSessionsTitle,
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
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleIconButton(
          // Flips to point right in Arabic.
          icon: Icons.chevron_left_rounded,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        const SizedBox(width: 16),
        Expanded(child: titleBlock),
        if (filter case final filter?) ...[
          const SizedBox(width: 12),
          Padding(padding: const EdgeInsets.only(top: 6), child: filter),
        ],
      ],
    );
  }
}
