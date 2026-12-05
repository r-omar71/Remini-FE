import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:remini/features/face_tracking/data/mediapipe_face_adapter.dart';
import 'package:remini/features/face_tracking/domain/face_observation.dart';
import 'package:remini/features/face_tracking/domain/frame_rotation.dart';

void main() {
  const size = Size(640, 480);

  FaceLandmarkerResult result({
    List<List<NormalizedLandmark>>? faces,
    List<List<MediaPipeCategory>> blendshapes = const [],
    List<Matrix> matrixes = const [],
  }) {
    return FaceLandmarkerResult(
      imageWidth: 640,
      imageHeight: 480,
      faceLandmarks:
          faces ??
          [
            List.generate(
              MediaPipeFaceAdapter.pointCount,
              (i) => NormalizedLandmark(x: 0.25 + i / 4000, y: 0.5, z: 0),
            ),
          ],
      faceBlendshapes: blendshapes,
      facialTransformationMatrixes: matrixes,
    );
  }

  Matrix identity() => Matrix(
    rows: 4,
    columns: 4,
    data: const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
  );

  group('MediaPipeFaceAdapter', () {
    test('the topology splits Google contours into features', () {
      final t = MediaPipeFaceAdapter.topology;

      expect(t.pointCount, 478);
      expect(t.features[FaceFeature.lips], hasLength(40));
      expect(t.features[FaceFeature.faceOval], hasLength(36));
      expect(t.features[FaceFeature.leftEye]!.first, (263, 249));
      expect(t.features[FaceFeature.rightEyebrow]!.first, (46, 53));
      expect(t.features[FaceFeature.leftIris], hasLength(4));
      expect(t.mesh, hasLength(2556));
    });

    test('scales points to pixels and reads blendshapes and pose', () {
      final faces = MediaPipeFaceAdapter.toObservations(
        result(
          blendshapes: [
            [
              const MediaPipeCategory(
                index: 1,
                score: 0.3,
                categoryName: 'browInnerUp',
              ),
            ],
          ],
          matrixes: [identity()],
        ),
        imageSize: size,
        rotation: FrameRotation.deg90,
        platform: TargetPlatform.iOS,
      );

      final face = faces.single;
      expect(face.points, hasLength(478));
      expect(face.points.first, const Offset(160, 240));
      expect(face.expressions, {'browInnerUp': 0.3});
      expect(face.headPose, const HeadPose(yaw: 0, pitch: 0, roll: 0));
      expect(face.topology, same(MediaPipeFaceAdapter.topology));
      expect(face.boundingBox.left, 160);
    });

    test('skips faces without the full point set', () {
      final faces = MediaPipeFaceAdapter.toObservations(
        result(
          faces: [
            [const NormalizedLandmark(x: 0.5, y: 0.5, z: 0)],
          ],
        ),
        imageSize: size,
        rotation: FrameRotation.deg0,
        platform: TargetPlatform.iOS,
      );

      expect(faces, isEmpty);
    });

    group('toEngineSpace', () {
      Offset point(FrameRotation rotation, TargetPlatform platform) =>
          MediaPipeFaceAdapter.toEngineSpace(
            0.25,
            0.5,
            imageSize: size,
            rotation: rotation,
            platform: platform,
          );

      test('keeps the input frame on iOS, like ML Kit there', () {
        expect(
          point(FrameRotation.deg90, TargetPlatform.iOS),
          const Offset(160, 240),
        );
      });

      test('turns into the upright frame on Android, like ML Kit there', () {
        // Input (160, 240) in 640×480.
        expect(
          point(FrameRotation.deg0, TargetPlatform.android),
          const Offset(160, 240),
        );
        expect(
          point(FrameRotation.deg90, TargetPlatform.android),
          const Offset(240, 160),
        );
        expect(
          point(FrameRotation.deg180, TargetPlatform.android),
          const Offset(480, 240),
        );
        expect(
          point(FrameRotation.deg270, TargetPlatform.android),
          const Offset(240, 480),
        );
      });
    });

    test('reads a 90° yaw from the face transform', () {
      // Rotation of 90° about y: x' = z, z' = -x (column-major data).
      final m = Matrix(
        rows: 4,
        columns: 4,
        data: const [0, 0, -1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1],
      );

      final pose = MediaPipeFaceAdapter.headPoseFrom(m);

      expect(pose.yaw, closeTo(90, 1e-6));
      expect(pose.pitch, closeTo(0, 1e-6));
      expect(pose.roll, closeTo(0, 1e-6));
    });
  });
}
