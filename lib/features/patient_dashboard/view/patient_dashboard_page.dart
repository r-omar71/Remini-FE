import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/layout/breakpoints.dart';
import 'package:remini/core/theme/app_colors.dart';
import 'package:remini/core/widgets/fade_slide_in.dart';
import 'package:remini/core/widgets/load_error_view.dart';
import 'package:remini/features/patient_dashboard/bloc/patient_dashboard_bloc.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/patient_dashboard/view/all_sessions_page.dart';
import 'package:remini/features/patient_dashboard/view/session_details_page.dart';
import 'package:remini/features/patient_dashboard/widgets/dashboard_header.dart';
import 'package:remini/features/patient_dashboard/widgets/patient_greeting.dart';
import 'package:remini/features/patient_dashboard/widgets/recent_sessions_card.dart';
import 'package:remini/features/patient_dashboard/widgets/start_session_card.dart';
import 'package:remini/features/patient_dashboard/widgets/trend_chart_card.dart';
import 'package:remini/features/session/repository/session_repository.dart';
import 'package:remini/features/session/view/camera_check_page.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// The patient dashboard: the caregiver's start screen.
class PatientDashboardPage extends StatelessWidget {
  const PatientDashboardPage({super.key});

  static const routePath = '/';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PatientDashboardBloc(
        context.read<PatientRepository>(),
        sessionsChanged: context.read<SessionRepository>().saved,
      )..add(const PatientDashboardStarted()),
      child: const PatientDashboardView(),
    );
  }
}

class PatientDashboardView extends StatelessWidget {
  const PatientDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<PatientDashboardBloc, PatientDashboardState>(
          builder: (context, state) => switch (state.status) {
            PatientDashboardStatus.loading when state.patient == null =>
              const Center(child: CircularProgressIndicator()),
            PatientDashboardStatus.failure => LoadErrorView(
              title: AppLocalizations.of(context).dashboardLoadError,
              errorCode: state.errorCode,
              onRetry: () => context.read<PatientDashboardBloc>().add(
                const PatientDashboardStarted(),
              ),
            ),
            _ => _Dashboard(state: state),
          },
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.state});

  final PatientDashboardState state;

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).dashboardComingSoon),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PatientDashboardBloc>();
    final patient = state.patient!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = ScreenSize.fromWidth(constraints.maxWidth);
        final gap = size.gap;

        final chart = TrendChartCard(
          sessions: state.trendSessions(DateTime.now()),
          range: state.range,
          onRangeChanged: (range) =>
              bloc.add(PatientDashboardRangeChanged(range)),
          size: size,
        );
        final start = StartSessionCard(
          size: size,
          // Camera check first, then the session. The bloc reloads by itself
          // once the new session is saved.
          onStart: () => context.push<void>(CameraCheckPage.routePath),
          // Sessions are tablet-only. A phone is told by its shorter side, so
          // it stays locked when turned sideways too.
          tabletOnly: MediaQuery.sizeOf(context).shortestSide < 600,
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
              SizedBox(height: size.isPhone ? 240 : 300, child: step(3, chart)),
            ],
          ),
        };

        final maxWidth = BoxConstraints(maxWidth: 1280);
        final sidePadding = EdgeInsets.symmetric(horizontal: size.pagePadding);

        return Column(
          children: [
            // The header stays put; only the content below it scrolls.
            Padding(
              padding: sidePadding.copyWith(
                top: size.isPhone ? 16 : 32,
                bottom: size.isPhone ? 8 : 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: maxWidth,
                  child: step(
                    0,
                    DashboardHeader(
                      size: size,
                      caregiver: state.caregiver,
                      onNotificationsPressed: () => _comingSoon(context),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () {
                  bloc.add(const PatientDashboardRefreshed());
                  // Keeps the spinner until the new data (or an error) arrives.
                  return bloc.stream.firstWhere(
                    (s) => s.status != PatientDashboardStatus.loading,
                  );
                },
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: sidePadding.copyWith(
                    top: size.isPhone ? 12 : 10,
                    bottom: 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: maxWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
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
                              onShowAll: () =>
                                  context.push(AllSessionsPage.routePath),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
