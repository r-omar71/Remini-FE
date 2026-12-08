import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/app/app.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_client.dart';
import 'package:remini/core/orientation/screen_orientation.dart';
import 'package:remini/features/patient_dashboard/repository/http_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';

/// Everything that must happen before the first frame: Flutter bindings,
/// allowed orientations, and the data sources the screens use.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Every screen turns freely; only the run-session screen locks itself to
  // landscape (see LandscapeOnly).
  await ScreenOrientation.allowAll();

  // Swap point for the backend. With `--dart-define=API_URL=...` the app
  // talks to the FastAPI backend at that address; without it, it reads
  // made-up data shaped like the API contract, so it runs with no backend.
  final PatientApi api = AppConfig.useRealBackend
      ? HttpPatientApi(ApiClient(baseUrl: AppConfig.apiUrl))
      : MockPatientApi();
  if (kDebugMode) {
    debugPrint(
      AppConfig.useRealBackend
          ? 'Remini: using the backend at ${AppConfig.apiUrl}'
          : 'Remini: using made-up data (no API_URL given)',
    );
  }

  // Swap point for the camera. Until the camera and face tracking are
  // connected (ARP-96, ARP-84), a fake camera passes the checks and reads
  // made-up reactions. Then add a `CameraService` that wraps the face
  // tracking module's `FaceTracker` (MediaPipe) and use it here; the
  // contract it must keep is documented in camera_service.dart.
  final CameraService camera = FakeCameraService();

  runApp(
    ReminiApp(
      patientRepository: PatientRepository(api),
      sessionRepository: SessionRepository(api),
      cameraService: camera,
    ),
  );
}
