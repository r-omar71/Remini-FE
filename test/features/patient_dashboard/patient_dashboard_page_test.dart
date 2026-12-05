import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/patient_dashboard/view/patient_dashboard_page.dart';
import 'package:remini/features/patient_dashboard/widgets/dashboard_header.dart';
import 'package:remini/features/patient_dashboard/widgets/trend_chart.dart';

import 'package:remini/features/session/view/run_session_page.dart';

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

    testWidgets('shows the chart tooltip only after a tap', (tester) async {
      await setSize(tester, const Size(1280, 800));
      await tester.pumpApp(const PatientDashboardPage());
      await tester.pumpAndSettle();

      final chart = find.byType(TrendChart);
      Finder tooltip(String text) =>
          find.descendant(of: chart, matching: find.text(text));

      // Nothing is selected at first.
      expect(tooltip('70% positive'), findsNothing);

      // Tap the latest session (the end of the chart): its tooltip shows.
      final topRight = tester.getTopRight(chart);
      await tester.tapAt(topRight + const Offset(-30, 100));
      await tester.pumpAndSettle();
      expect(tooltip('70% positive'), findsOneWidget);

      // Tap an older session: the tooltip moves to it.
      final topLeft = tester.getTopLeft(chart);
      await tester.tapAt(topLeft + const Offset(70, 100));
      await tester.pumpAndSettle();
      expect(tooltip('70% positive'), findsNothing);
      expect(
        find.descendant(of: chart, matching: find.textContaining('% positive')),
        findsOneWidget,
      );

      // Tap outside the chart: the tooltip goes away.
      await tester.tapAt(const Offset(640, 20));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: chart, matching: find.textContaining('% positive')),
        findsNothing,
      );
    });

    testWidgets('on a phone, Start session only shows a use-the-tablet note', (
      tester,
    ) async {
      await setSize(tester, const Size(390, 844));
      await tester.pumpApp(const PatientDashboardPage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start session'));
      await tester.pumpAndSettle();

      expect(find.text('Sessions run on the tablet'), findsOneWidget);
      expect(find.byType(RunSessionPage), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Sessions run on the tablet'), findsNothing);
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
