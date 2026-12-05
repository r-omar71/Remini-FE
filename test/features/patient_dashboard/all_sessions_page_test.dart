import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/patient_dashboard/view/all_sessions_page.dart';
import 'package:remini/features/patient_dashboard/widgets/session_row.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('AllSessionsPage', () {
    for (final size in const [
      Size(1280, 800),
      Size(800, 1280),
      Size(390, 844),
    ]) {
      testWidgets('shows totals and every session at $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpApp(const AllSessionsPage());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('All sessions'), findsOneWidget);
        expect(find.text('Sessions done'), findsOneWidget);
        expect(find.textContaining('photo reactions'), findsNWidgets(2));
        if (size.width >= 1024) {
          expect(find.byType(SessionRow), findsWidgets);
        }
      });
    }

    testWidgets('is right-to-left in Arabic', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpApp(const AllSessionsPage(), locale: const Locale('ar'));
      await tester.pumpAndSettle();

      expect(find.text('كل الجلسات'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('كل الجلسات'))),
        TextDirection.rtl,
      );
    });
  });
}
