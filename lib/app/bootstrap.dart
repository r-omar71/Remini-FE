import 'package:material_ui/material_ui.dart';
import 'package:remini/app/app.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/orientation/screen_orientation.dart';
import 'package:remini/features/face_tracking/data/mediapipe_face_tracker.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/face_tracking_camera_service.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';

/// Everything that must happen before the first frame: Flutter bindings,
/// allowed orientations, and the data sources the screens use.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Every screen turns freely; only the run-session screen locks itself to
  // landscape (see LandscapeOnly).
  await ScreenOrientation.allowAll();

  // Swap point for the backend. Until the endpoints exist, the app reads
  // made-up data shaped like the API contract. When they do, add an
  // `HttpPatientApi implements PatientApi` that calls AppConfig.apiUrl and
  // use it here; nothing else changes.
  final PatientApi api = MockPatientApi();

  // The camera: MediaPipe face tracking on the tablet's front camera
  // (ARP-96). Reactions come later, with the smile rule / emotion model
  // (ARP-84). `--dart-define=FAKE_CAMERA=true` uses the pretend camera
  // instead, which passes the checks and reads made-up reactions.
  final CameraService camera = AppConfig.fakeCamera
      ? FakeCameraService()
      : FaceTrackingCameraService(tracker: MediaPipeFaceTracker());

  runApp(
    ReminiApp(
      patientRepository: PatientRepository(api),
      sessionRepository: SessionRepository(api),
      cameraService: camera,
    ),
  );
}
