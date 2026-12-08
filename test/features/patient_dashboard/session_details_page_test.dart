import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/bloc/session_details_bloc.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/view/session_details_page.dart';
import 'package:remini/features/patient_dashboard/widgets/session_memory_row.dart';

import '../../helpers/pump_app.dart';

/// The latest mock session (10 photos, 7 positive, 3 neutral).
final _latest = MockPatientApi.sessionId(0);

void main() {
  group('SessionDetailsPage', () {
    for (final size in const [
      Size(1280, 800),
      Size(800, 1280),
      Size(390, 844),
    ]) {
      testWidgets('shows totals and each photo at $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpApp(SessionDetailsPage(sessionId: _latest));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Memories shown'), findsOneWidget);
        expect(find.text('10 memories'), findsOneWidget);
        expect(find.byType(SessionMemoryRow), findsWidgets);
      });
    }

    testWidgets('is right-to-left in Arabic', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpApp(
        SessionDetailsPage(sessionId: _latest),
        locale: const Locale('ar'),
      );
      await tester.pumpAndSettle();

      expect(find.text('الذكريات المعروضة'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('الذكريات المعروضة'))),
        TextDirection.rtl,
      );
    });
  });

  test('an unknown session fails with session_not_found', () async {
    final bloc = SessionDetailsBloc(
      testPatientRepository(),
      sessionId: '00000000-0000-4000-8000-00000000dead',
    )..add(const SessionDetailsStarted());
    final state = await bloc.stream.firstWhere(
      (s) => s.status == SessionDetailsStatus.failure,
    );
    expect(state.errorCode, ApiException.sessionNotFoundCode);
    await bloc.close();
  });
}
