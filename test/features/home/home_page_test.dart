import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/home/view/home_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('HomePage', () {
    testWidgets('shows the app name in English', (tester) async {
      await tester.pumpApp(const HomePage());

      expect(find.text('Remini'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold))),
        TextDirection.ltr,
      );
    });

    testWidgets('switches to Arabic and right-to-left', (tester) async {
      await tester.pumpApp(const HomePage(), locale: const Locale('ar'));

      expect(find.text('ريميني'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold))),
        TextDirection.rtl,
      );
    });
  });
}
