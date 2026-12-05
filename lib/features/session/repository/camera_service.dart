import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/camera_reading.dart';

/// The tablet's front camera, face tracking and reaction reader.
///
/// This is the one place to swap when the camera work is ready:
/// `FakeCameraService` today, the real camera with MediaPipe face tracking
/// (ARP-96) and the smile rule / emotion model (ARP-84) later. Screens and
/// blocs only talk to this interface.
///
/// Everything runs on the tablet. Only reaction labels leave it, never
/// camera images (NFR-4).
abstract interface class CameraService {
  /// Version tag saved with every reaction, e.g. `smile-v1`.
  String get modelVersion;

  /// Turns the camera on for [user] (a screen's bloc). Call [stop] with the
  /// same user when the screen closes or the session pauses.
  ///
  /// The camera stays on while any user still holds it, so the camera check
  /// can hand over to the session without the camera going off in between.
  Future<void> start(Object user);

  /// Lets go of the camera for [user]. It turns off when no one holds it.
  Future<void> stop(Object user);

  /// What the camera sees, a few times a second while it is on: used by the
  /// camera check and the small camera card during a session.
  Stream<CameraReading> get readings;

  /// One label each time the reader decides how the patient is reacting.
  Stream<ReactionLabel> get reactions;
}
