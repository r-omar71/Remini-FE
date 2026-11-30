import 'package:go_router/go_router.dart';
import 'package:remini/features/home/view/home_page.dart';

/// All screens and their paths. Add new routes here.
GoRouter createRouter() => GoRouter(
  initialLocation: HomePage.routePath,
  routes: [
    GoRoute(
      path: HomePage.routePath,
      builder: (context, state) => const HomePage(),
    ),
  ],
);
