import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';

void main() {
  // testWidgets runs on fake time, so pump moves the camera's timers.
  testWidgets('stays on while another screen still holds it', (tester) async {
    final camera = FakeCameraService(reactionEvery: const Duration(seconds: 1));
    final reactions = <ReactionLabel>[];
    final sub = camera.reactions.listen(reactions.add);
    addTearDown(sub.cancel);
    final check = Object();
    final session = Object();

    await camera.start(check);
    await camera.start(session); // The session opens before the check closes.
    await camera.stop(check);
    await tester.pump(const Duration(seconds: 3));
    expect(reactions, hasLength(3));

    await camera.stop(session);
    await tester.pump(const Duration(seconds: 3));
    expect(reactions, hasLength(3));
  });
}
