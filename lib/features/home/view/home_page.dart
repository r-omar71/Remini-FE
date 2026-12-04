import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/network/api_error_text.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/widgets/fade_slide_in.dart';
import 'package:remini/features/home/bloc/home_bloc.dart';
import 'package:remini/features/home/repository/patient_repository.dart';
import 'package:remini/features/home/widgets/dashboard_header.dart';
import 'package:remini/features/home/widgets/patient_greeting.dart';
import 'package:remini/features/home/widgets/recent_sessions_card.dart';
import 'package:remini/features/home/widgets/start_session_card.dart';
import 'package:remini/features/home/widgets/trend_chart_card.dart';
import 'package:remini/features/session/view/run_session_page.dart';
import 'package:remini/features/session_details/view/session_details_page.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// The patient dashboard: the caregiver's start screen.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const routePath = '/';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          HomeBloc(context.read<PatientRepository>())..add(const HomeStarted()),
      child: const HomeView(),
    );
  }
}

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) => switch (state.status) {
            HomeStatus.loading when state.patient == null => const Center(
              child: CircularProgressIndicator(),
            ),
            HomeStatus.failure => _ErrorView(code: state.errorCode),
            _ => _Dashboard(state: state),
          },
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.state});

  final HomeState state;

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).homeComingSoon)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<HomeBloc>();
    final patient = state.patient!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = ScreenSize.fromWidth(constraints.maxWidth);
        final gap = size.gap;

        final chart = TrendChartCard(
          sessions: state.trendSessions(DateTime.now()),
          range: state.range,
          onRangeChanged: (range) => bloc.add(HomeRangeChanged(range)),
          size: size,
        );
        final start = StartSessionCard(
          size: size,
          onStart: () => context.push(RunSessionPage.routePath),
        );

        // Cards come in one after another.
        Widget step(int i, Widget child) => FadeSlideIn(
          delay: Duration(milliseconds: 70 * i),
          child: child,
        );

        final Widget topCards = switch (size) {
          ScreenSize.tabletLandscape => SizedBox(
            height: 290,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: step(2, chart)),
                SizedBox(width: gap),
                SizedBox(width: 340, child: step(3, start)),
              ],
            ),
          ),
          _ => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              step(2, start),
              SizedBox(height: gap),
              SizedBox(height: size.isPhone ? 270 : 300, child: step(3, chart)),
            ],
          ),
        };

        return RefreshIndicator(
          onRefresh: () {
            bloc.add(const HomeRefreshed());
            // Keeps the spinner until the new data (or an error) arrives.
            return bloc.stream.firstWhere(
              (s) => s.status != HomeStatus.loading,
            );
          },
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              size.pagePadding,
              size.isPhone ? 16 : 32,
              size.pagePadding,
              32,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    step(
                      0,
                      DashboardHeader(
                        size: size,
                        caregiver: state.caregiver,
                        onNotificationsPressed: () => _comingSoon(context),
                      ),
                    ),
                    SizedBox(height: size.isPhone ? 20 : 22),
                    step(
                      1,
                      PatientGreeting(
                        patient: patient,
                        memoryBankSize: state.memoryBankSize,
                        size: size,
                      ),
                    ),
                    SizedBox(height: size.isPhone ? 20 : 24),
                    topCards,
                    SizedBox(height: size.isPhone ? 22 : 26),
                    step(
                      4,
                      RecentSessionsSection(
                        sessions: state.recentSessions,
                        size: size,
                        onSessionTap: (session) => context.push(
                          SessionDetailsPage.pathFor(session.id),
                        ),
                        onShowAll: () => _comingSoon(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppColors.lavender,
            ),
            const SizedBox(height: 16),
            Text(l10n.homeLoadError, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              l10n.apiError(code),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedText,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () =>
                  context.read<HomeBloc>().add(const HomeStarted()),
              child: Text(l10n.homeRetry),
            ),
          ],
        ),
      ),
    );
  }
}
