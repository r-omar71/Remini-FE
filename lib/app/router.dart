import 'package:go_router/go_router.dart';
import 'package:remini/core/orientation/screen_orientation.dart';
import 'package:remini/features/patient_dashboard/view/all_sessions_page.dart';
import 'package:remini/features/patient_dashboard/view/patient_dashboard_page.dart';
import 'package:remini/features/patient_dashboard/view/session_details_page.dart';
import 'package:remini/features/session/view/camera_check_page.dart';
import 'package:remini/features/session/view/run_session_page.dart';

/// All screens and their paths. Add new routes here.
GoRouter createRouter() => GoRouter(
  initialLocation: PatientDashboardPage.routePath,
  routes: [
    GoRoute(
      path: PatientDashboardPage.routePath,
      builder: (context, state) => const PatientDashboardPage(),
    ),
    GoRoute(
      path: AllSessionsPage.routePath,
      builder: (context, state) => const AllSessionsPage(),
    ),
    GoRoute(
      path: SessionDetailsPage.routePath,
      builder: (context, state) => SessionDetailsPage(
        sessionId: state.pathParameters[SessionDetailsPage.idParam]!,
      ),
    ),
    // The session screens are tablet only and always landscape.
    GoRoute(
      path: CameraCheckPage.routePath,
      builder: (context, state) =>
          const LandscapeOnly(child: CameraCheckPage()),
    ),
    GoRoute(
      path: RunSessionPage.routePath,
      builder: (context, state) => const LandscapeOnly(child: RunSessionPage()),
    ),
  ],
);
