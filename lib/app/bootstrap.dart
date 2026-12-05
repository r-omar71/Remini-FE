import 'package:material_ui/material_ui.dart';
import 'package:remini/app/app.dart';
import 'package:remini/core/orientation/screen_orientation.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';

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

  runApp(ReminiApp(patientRepository: PatientRepository(api)));
}
