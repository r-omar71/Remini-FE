import 'package:go_router/go_router.dart';
import 'package:remini/core/orientation/screen_orientation.dart';
import 'package:remini/features/home/view/home_page.dart';
import 'package:remini/features/session/view/run_session_page.dart';
import 'package:remini/features/session_details/view/session_details_page.dart';

/// All screens and their paths. Add new routes here.
GoRouter createRouter() => GoRouter(
  initialLocation: HomePage.routePath,
  routes: [
    GoRoute(
      path: HomePage.routePath,
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: SessionDetailsPage.routePath,
      builder: (context, state) => SessionDetailsPage(
        sessionId: state.pathParameters[SessionDetailsPage.idParam]!,
      ),
    ),
    // The only screen locked to landscape.
    GoRoute(
      path: RunSessionPage.routePath,
      builder: (context, state) => const LandscapeOnly(child: RunSessionPage()),
    ),
  ],
);
