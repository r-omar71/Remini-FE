import 'dart:async';
import 'dart:math';

import 'package:remini/features/patient_dashboard/repository/patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/models/session_photo.dart';
import 'package:remini/features/session/models/session_record.dart';

/// Loads the photos for a session and saves the finished session. Uses the
/// same [PatientApi] as the dashboard, so the mock and the real backend are
/// swapped in one place.
class SessionRepository {
  SessionRepository(this._api, {Random? random})
    : _random = random ?? Random.secure();

  final PatientApi _api;
  final Random _random;
  final _saved = StreamController<SessionRecord>.broadcast();

  /// Fires after each session is saved, so the dashboard can reload.
  Stream<SessionRecord> get saved => _saved.stream;

  /// `GET /patients/{patient_id}/session-photos`: the `memories`, in the
  /// order the server sends them (`manual_order` first, then photos without
  /// one). Not sorted again here.
  Future<List<SessionPhoto>> getSessionPhotos(String patientId) async =>
      readJson(
        await _api.getSessionPhotos(patientId),
        (json) => [
          for (final item in json['memories']! as List<Object?>)
            SessionPhoto.fromJson(item! as Map<String, Object?>),
        ],
      );

  /// `POST /sessions`.
  Future<void> saveSession(SessionRecord record) async {
    await _api.saveSession(record.toJson());
    _saved.add(record);
  }

  /// A new random (version 4) UUID for a session.
  String newSessionId() {
    final bytes = [for (var i = 0; i < 16; i++) _random.nextInt(256)];
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')];
    return [
      hex.sublist(0, 4).join(),
      hex.sublist(4, 6).join(),
      hex.sublist(6, 8).join(),
      hex.sublist(8, 10).join(),
      hex.sublist(10).join(),
    ].join('-');
  }
}
