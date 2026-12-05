import 'dart:convert';
import 'dart:math';

import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';

/// Made-up backend for Sprint 1, until the real endpoints exist.
///
/// Every response is built as the JSON text the backend will send (snake_case
/// keys, UUID ids, UTC ISO dates, durations in seconds, reaction counts per
/// label) and decoded with `jsonDecode`, so the parsing code is the same one
/// the real API will use. Dates are relative to "now" so the chart always has
/// recent sessions to show.
class MockPatientApi implements PatientApi {
  MockPatientApi({
    this.latency = const Duration(milliseconds: 450),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Pretend network delay, so loading states are visible.
  final Duration latency;

  static const _descriptions = [
    'Our wedding day, 1972',
    'First house in Makkah',
    'Grandchildren at Eid',
    'Trip to Taif, 1985',
    'Family dinner',
    'Hajj with my sister, 1990',
    'The farm in Al-Hada',
    'Graduation of Khalid',
    'بيت العائلة في جدة',
    'Picnic at the corniche',
    'Ramadan with the neighbours',
    'First day at school',
  ];

  final DateTime Function() _clock;

  @override
  Future<Object?> getPatient(String patientId) async {
    await Future<void>.delayed(latency);
    _checkPatient(patientId);
    return jsonDecode('''
      {
        "patient_id": "$patientId",
        "name": "Fatimah Ahmed",
        "birth_date": "1948-03-14"
      }
    ''');
  }

  @override
  Future<Object?> getSessionPhotos(String patientId) async {
    await Future<void>.delayed(latency);
    _checkPatient(patientId);
    final items = [
      for (var i = 0; i < _descriptions.length; i++)
        {
          'memory_id': _uuid(0x100 + i),
          'description': _descriptions[i],
          'image_url': '${AppConfig.apiUrl}/media/memory_${i + 1}.jpg',
          'manual_order': i + 1,
        },
    ];
    return jsonDecode(jsonEncode(items));
  }

  @override
  Future<Object?> getSessions(String patientId, {int limit = 20}) async {
    await Future<void>.delayed(latency);
    _checkPatient(patientId);
    final items = _sessionItems(_clock().toUtc());
    return jsonDecode(jsonEncode(items.take(limit).toList()));
  }

  @override
  Future<Object?> getSession(String sessionId) async {
    await Future<void>.delayed(latency);
    final sessions = _sessionItems(_clock().toUtc());
    final index = sessions.indexWhere((s) => s['session_id'] == sessionId);
    if (index < 0) {
      throw ApiException.fromJson(
        jsonDecode('''
          {"error": {"code": "session_not_found",
                     "message": "Session $sessionId was not found."}}
        '''),
        statusCode: 404,
      );
    }
    final session = sessions[index];
    final start = DateTime.parse(session['start_time']! as String);
    final seconds = session['actual_duration']! as int;
    final pos = session['positive_count']! as int;
    final neu = session['neutral_count']! as int;
    final unk = session['unknown_count']! as int;
    final shown = pos + neu + unk;

    // One reaction per photo shown, mixed in a fixed (seeded) order so the
    // counts match the session row and every run looks the same.
    final order = [
      ...List.filled(pos, 'positive'),
      ...List.filled(neu, 'neutral'),
      ...List.filled(unk, 'unknown'),
    ]..shuffle(Random(index));

    // Photos stay on screen 30–45 s; the times add up to actual_duration.
    final weights = [for (var k = 0; k < shown; k++) 30 + (k * 5 + index) % 16];
    final totalWeight = weights.fold(0, (a, b) => a + b);
    var shownAt = start;
    final memories = <Map<String, Object?>>[];
    for (var k = 0; k < shown; k++) {
      final memoryIndex = (k + index * 3) % _descriptions.length;
      memories.add({
        'memory_id': _uuid(0x100 + memoryIndex),
        'description': _descriptions[memoryIndex],
        'image_url': '${AppConfig.apiUrl}/media/memory_${memoryIndex + 1}.jpg',
        'display_order': k + 1,
        'shown_at': _iso(shownAt),
        'positive_count': order[k] == 'positive' ? 1 : 0,
        'neutral_count': order[k] == 'neutral' ? 1 : 0,
        'negative_count': 0,
        'unknown_count': order[k] == 'unknown' ? 1 : 0,
      });
      shownAt = shownAt.add(
        Duration(seconds: (seconds * weights[k] / totalWeight).round()),
      );
    }
    final read = pos + neu;
    return jsonDecode(
      jsonEncode({
        ...session,
        'patient_id': AppConfig.testPatientId,
        'end_time': _iso(start.add(Duration(seconds: seconds))),
        'planned_duration': null,
        'percent_positive': read == 0 ? 0 : (pos * 100 / read).round(),
        'memories': memories,
      }),
    );
  }

  /// The patient's finished sessions, newest first, as
  /// `GET /patients/{id}/sessions` returns them.
  List<Map<String, Object?>> _sessionItems(DateTime now) {
    // (days ago, hour, minute, seconds on screen, positive, neutral, unknown,
    // status). Sprint 1 never produces "negative".
    const rows = [
      (1, 10, 30, 905, 7, 3, 0, 'completed'),
      (8, 11, 0, 720, 5, 3, 0, 'completed'),
      (15, 9, 40, 610, 4, 4, 0, 'completed'),
      (22, 10, 15, 540, 5, 2, 1, 'completed'),
      (29, 16, 5, 300, 2, 3, 0, 'ended_early'),
      (36, 10, 0, 660, 4, 4, 0, 'completed'),
      (50, 11, 20, 600, 3, 4, 1, 'completed'),
      (64, 9, 50, 480, 2, 4, 0, 'completed'),
    ];
    return [
      for (final (i, row) in rows.indexed)
        () {
          final (daysAgo, hour, minute, seconds, pos, neu, unk, status) = row;
          final day = now.subtract(Duration(days: daysAgo));
          final start = DateTime.utc(
            day.year,
            day.month,
            day.day,
            hour,
            minute,
          );
          return <String, Object?>{
            'session_id': _uuid(0x200 + i),
            'start_time': _iso(start),
            'actual_duration': seconds,
            'status': status,
            'photos_shown': pos + neu + unk,
            'positive_count': pos,
            'neutral_count': neu,
            'negative_count': 0,
            'unknown_count': unk,
          };
        }(),
    ];
  }

  @override
  Future<Object?> getCurrentUser() async {
    await Future<void>.delayed(latency);
    return jsonDecode('''
      {
        "user_id": "${_uuid(0x001)}",
        "name": "Noura Ali",
        "role": "caregiver"
      }
    ''');
  }

  void _checkPatient(String patientId) {
    if (patientId != AppConfig.testPatientId) {
      throw ApiException.fromJson(
        jsonDecode('''
          {"error": {"code": "patient_not_found",
                     "message": "Patient $patientId was not found."}}
        '''),
        statusCode: 404,
      );
    }
  }

  /// `2026-11-26T10:00:05Z`, the contract's date format.
  static String _iso(DateTime utc) =>
      '${utc.toIso8601String().split('.').first}Z';

  /// Stable fake UUIDs, so ids don't change between runs.
  static String _uuid(int n) =>
      '00000000-0000-4000-8000-${n.toRadixString(16).padLeft(12, '0')}';
}
