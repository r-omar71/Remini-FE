import 'package:flutter_test/flutter_test.dart';
import 'package:remini/app/app.dart';
import 'package:remini/features/patient_dashboard/view/patient_dashboard_page.dart';
import 'package:remini/features/session/repository/session_repository.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('ReminiApp starts on the patient dashboard', (tester) async {
    await tester.pumpWidget(
      ReminiApp(
        patientRepository: testPatientRepository(),
        sessionRepository: SessionRepository(testApi()),
        cameraService: testCamera(),
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PatientDashboardPage), findsOneWidget);
  });
}
