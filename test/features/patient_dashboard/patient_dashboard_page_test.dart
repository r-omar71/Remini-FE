import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/patient_dashboard/view/patient_dashboard_page.dart';
import 'package:remini/features/patient_dashboard/widgets/dashboard_header.dart';
import 'package:remini/features/patient_dashboard/widgets/trend_chart.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('PatientDashboardPage', () {
    Future<void> setSize(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('shows the dashboard in English, left-to-right', (
      tester,
    ) async {
      await setSize(tester, const Size(1280, 800));
      await tester.pumpApp(const PatientDashboardPage());
      await tester.pumpAndSettle();

      expect(find.text('Fatimah Ahmed'), findsOneWidget);
      expect(find.text('Ready for a session?'), findsOneWidget);
      expect(find.text('Recent sessions'), findsOneWidget);
      expect(find.byType(TrendChart), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold))),
        TextDirection.ltr,
      );
    });

    testWidgets('switches to Arabic and right-to-left', (tester) async {
      await setSize(tester, const Size(1280, 800));
      await tester.pumpApp(
        const PatientDashboardPage(),
        locale: const Locale('ar'),
      );
      await tester.pumpAndSettle();

      expect(find.text('جاهز لبدء جلسة؟'), findsOneWidget);
      // Typed text is shown as typed, never translated.
      expect(find.text('Fatimah Ahmed'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold))),
        TextDirection.rtl,
      );
    });

    for (final size in const [Size(800, 1280), Size(390, 844)]) {
      testWidgets('lays out without overflow at $size', (tester) async {
        await setSize(tester, size);
        await tester.pumpApp(const PatientDashboardPage());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Start session'), findsOneWidget);
      });
    }

    testWidgets('tapping a chart point moves the tooltip', (tester) async {
      await setSize(tester, const Size(1280, 800));
      await tester.pumpApp(const PatientDashboardPage());
      await tester.pumpAndSettle();

      // The latest session (70% positive) is selected first.
      final chart = find.byType(TrendChart);
      expect(
        find.descendant(of: chart, matching: find.text('70% positive')),
        findsOneWidget,
      );

      // Tap near the start of the chart: an older session.
      final topLeft = tester.getTopLeft(chart);
      await tester.tapAt(topLeft + const Offset(70, 100));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: chart, matching: find.text('70% positive')),
        findsNothing,
      );
    });

    testWidgets('keeps the header in place while the page scrolls', (
      tester,
    ) async {
      await setSize(tester, const Size(390, 844));
      await tester.pumpApp(const PatientDashboardPage());
      await tester.pumpAndSettle();

      final header = find.byType(DashboardHeader);
      final before = tester.getTopLeft(header);
      await tester.drag(find.text('Recent sessions'), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(header), before);
    });
  });
}
