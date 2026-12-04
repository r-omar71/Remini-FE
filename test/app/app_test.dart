import 'package:flutter_test/flutter_test.dart';
import 'package:remini/app/app.dart';
import 'package:remini/features/home/view/home_page.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('ReminiApp starts on the patient dashboard', (tester) async {
    await tester.pumpWidget(
      ReminiApp(patientRepository: testPatientRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });
}
