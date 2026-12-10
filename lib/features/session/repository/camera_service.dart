import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart' show BuildContext, Widget;
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/models/live_smile.dart';

/// Why the camera could not start, or had to stop.
///
/// Matches `FaceTrackerFailure` in the face tracking module one to one, so
/// the real service only has to pass the value through.
enum CameraFailure { permissionDenied, noCamera, unknown }

/// Thrown by [CameraService.start], or delivered as an error on
/// [CameraService.readings] when the camera stops by itself (the face engine
/// failed, the app lost the camera). After it, [CameraService.start] can be
/// called again to retry.
///
/// Not named `CameraException` because the `camera` package already uses
/// that name, and the real service imports both.
class CameraServiceException implements Exception {
  const CameraServiceException(this.failure, [this.details]);

  final CameraFailure failure;

  /// For logs only; never shown to the caregiver.
  final String? details;

  @override
  String toString() =>
      'CameraServiceException(${failure.name}'
      '${details == null ? '' : ': $details'})';
}

/// The tablet's front camera, face tracking and reaction reader.
///
/// This is the one place to swap between cameras: `FaceTrackingCameraService`
/// (the face tracking module's `FaceTracker`, MediaPipe Face Landmarker,
/// ARP-96, plus the smile rule, ARP-84) or the pretend `FakeCameraService`.
/// The emotion model will replace the smile rule behind the same interface.
/// Screens and blocs only talk to this interface.
///
/// Everything runs on the tablet. Only reaction labels leave it, never
/// camera images (NFR-4).
abstract interface class CameraService {
  /// Version tag saved with every reaction, e.g. `smile-v1`.
  String get modelVersion;

  /// Turns the camera on for [user] (a screen's bloc). Call [stop] with the
  /// same user when the screen closes or the session pauses. Calling it again
  /// for a user that already holds the camera does nothing.
  ///
  /// The camera stays on while any user still holds it, so the camera check
  /// can hand over to the session without the camera going off in between.
  /// Implementations must record [user] **before** their first `await`, so a
  /// [stop] from another user that arrives while the camera is still opening
  /// does not turn it off.
  ///
  /// Throws [CameraServiceException] if the camera can't be opened (for
  /// example, camera permission was denied). [user] then doesn't hold the
  /// camera.
  Future<void> start(Object user);

  /// Lets go of the camera for [user]. It turns off when no one holds it.
  Future<void> stop(Object user);

  /// What the camera sees, a few times a second while it is on: used by the
  /// camera check and the small camera card during a session.
  ///
  /// A broadcast stream: listen before calling [start] so the first reading
  /// isn't missed. A [CameraServiceException] error means the camera stopped
  /// and [start] must be called again; any other error affects one reading.
  Stream<CameraReading> get readings;

  /// One label each time the reader decides how the patient is reacting:
  /// every few seconds while the camera is on (the real camera every
  /// `SmileRuleConfig.readingInterval`), none while it is off. `unknown`
  /// means no usable face for most of that time. The session keeps every
  /// label read while a photo is on screen and saves the most frequent one.
  ///
  /// A broadcast stream with no errors: camera failures arrive on
  /// [readings].
  Stream<ReactionLabel> get reactions;

  /// What the reaction reader sees right now, every frame while the camera
  /// is on; `null` while it is off. For the live meter in the session's
  /// camera view, shown to the jury. A listenable rather than a stream so
  /// only the meter repaints at the camera's frame rate, not the screen.
  ValueListenable<LiveSmile?> get liveSmile;

  /// The live camera picture, fitted to fill a 4:3 box and mirrored like a
  /// mirror. The real service returns the `camera` package's preview here,
  /// so screens never depend on that package.
  ///
  /// `faceInPosition` in [readings] must be worked out against
  /// `FaceGuide.ovalIn` for this same box, so the oval the caregiver sees and
  /// the check agree.
  Widget buildPreview(BuildContext context);
}
