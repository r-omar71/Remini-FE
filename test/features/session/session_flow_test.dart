import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/app/app.dart';
import 'package:remini/features/session/repository/session_repository.dart';
import 'package:remini/features/session/view/camera_check_page.dart';
import 'package:remini/features/session/view/run_session_page.dart';
import 'package:remini/features/session/widgets/reaction_analytics_panel.dart';
import 'package:remini/features/session/widgets/session_hud.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<void> wait(WidgetTester tester, [int ms = 600]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('camera check, session, end early and back ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final api = testApi();
      await tester.pumpWidget(
        ReminiApp(
          patientRepository: testPatientRepository(api),
          sessionRepository: SessionRepository(api),
          cameraService: testCamera(),
          showSplash: false,
          locale: locale,
        ),
      );
      await wait(tester, 1500);
      final en = locale.languageCode == 'en';

      // Dashboard -> camera check.
      await tester.tap(find.text(en ? 'Start session' : 'ابدأ الجلسة'));
      await wait(tester);
      expect(find.byType(CameraCheckPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Start unlocks once the face is in the oval.
      await wait(tester, 800);
      expect(
        find.text(en ? 'Face position: good' : 'وضع الوجه: جيد'),
        findsOneWidget,
      );
      await tester.tap(find.text(en ? 'Start session' : 'ابدأ الجلسة'));
      await wait(tester, 1200);
      expect(find.byType(RunSessionPage), findsOneWidget);
      expect(find.byType(SessionControls), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tapping the corner card puts the camera and the analytics on the
      // big screen, and tapping it again brings the photo back.
      expect(find.byType(ReactionAnalyticsPanel), findsNothing);
      await tester.tap(find.byType(CameraMiniCard));
      await wait(tester);
      expect(find.byType(ReactionAnalyticsPanel), findsOneWidget);
      expect(find.byType(SessionCameraView), findsOneWidget);
      expect(
        find.text(en ? 'Reading the face' : 'جارٍ قراءة الوجه'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(CameraMiniCard));
      await wait(tester);
      expect(find.byType(ReactionAnalyticsPanel), findsNothing);

      // Pause, resume, then end early.
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await wait(tester);
      expect(
        find.text(en ? 'Session paused' : 'الجلسة متوقفة مؤقتًا'),
        findsOneWidget,
      );
      await tester.tap(find.text(en ? 'Tap to resume' : 'اضغط للمتابعة'));
      await wait(tester);
      await tester.tap(find.byIcon(Icons.stop_rounded));
      await wait(tester);
      expect(
        find.text(en ? 'End this session?' : 'إنهاء هذه الجلسة؟'),
        findsOneWidget,
      );
      await tester.tap(find.text(en ? 'End session' : 'إنهاء الجلسة'));
      await wait(tester);
      expect(find.text(en ? 'Session ended' : 'انتهت الجلسة'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Back on the dashboard, the new session is listed.
      await tester.tap(find.text(en ? 'Done' : 'تم'));
      await wait(tester, 1500);
      expect(find.byType(RunSessionPage), findsNothing);
      expect(
        find.textContaining(en ? 'Ended early' : 'انتهت مبكرًا'),
        findsWidgets,
      );
    });
  }
}
