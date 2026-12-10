import 'package:flutter_test/flutter_test.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/live_smile.dart';

void main() {
  LiveSmile live(FaceReadability readability, {bool smiling = false}) =>
      LiveSmile(
        score: 0.4,
        readability: readability,
        isSmiling: smiling,
        smileOn: 0.5,
        smileOff: 0.3,
      );

  test('the live label follows the smile rule for this moment', () {
    expect(
      live(FaceReadability.readable, smiling: true).label,
      ReactionLabel.positive,
    );
    expect(live(FaceReadability.readable).label, ReactionLabel.neutral);
    expect(
      live(FaceReadability.headTurned, smiling: true).label,
      ReactionLabel.unknown,
    );
    expect(live(FaceReadability.noFace).label, ReactionLabel.unknown);
  });
}
