import 'dart:convert';
import 'dart:math';

import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';

/// Made-up backend for development and tests, shaped exactly like the real
/// one.
///
/// It follows the backend's API contract (`docs/API_CONTRACT.md` in the
/// Remini-BE repo, version 0.1.1) field for field: the same wrapper objects,
/// one `reaction` object (or `null`) per photo shown, the same nullable
/// fields, the same error codes and HTTP statuses. Its data is the backend's
/// seed (`scripts/seed.py`): the same patient ID, memory IDs and photo
/// descriptions, so the mock and the real server look the same.
///
/// [saveSession] checks the body the way the server does (required keys, no
/// unknown keys at any level, value lists, UTC times) and throws a 422
/// `validation_error` otherwise, so a wrong body fails in tests, not only
/// against the real server. `test/fixtures/contract/` holds the contract's
/// examples, and the tests check this mock against them.
///
/// Every response is encoded and decoded with `jsonDecode`, so the parsing
/// code is the same one the real API uses. Session dates are relative to
/// "now" so the chart always has recent sessions to show.
class MockPatientApi implements PatientApi {
  MockPatientApi({
    this.latency = const Duration(milliseconds: 450),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Pretend network delay, so loading states are visible.
  final Duration latency;

  final DateTime Function() _clock;

  /// The seeded patient (`PATIENT_ID` in `scripts/seed.py`).
  static const patientId = 'a1b2c3d4-0000-0000-0000-000000000001';

  static const _patientName = 'فاطمة';
  static const _birthDate = '1948-03-15';

  /// The seed's photos: (file name, description). The list order is
  /// `manual_order` 1 to 12.
  static const _photos = [
    ('01-old-house-jeddah.jpg', 'بيتنا القديم في جدة البلد'),
    ('02-henna-night.jpg', 'ليلة حنّا بنتي سمية'),
    ('03-first-car.jpg', 'Our first car, 1970'),
    ('04-makkah.jpg', 'آخر عمرة لي'),
    ('05-ahmed-little.jpg', 'أحمد وهو صغير'),
    ('06-ahmed-winter-coat.jpg', "Ahmed's first winter coat"),
    ('07-farm-horses.jpg', 'رحلة المزرعة مع الخيل'),
    ('08-holiday-house.jpg', 'Our summer trip abroad, 1985'),
    ('09-cat-lulu.jpg', 'قطتنا لولو'),
    ('10-ahmed-graduation.jpg', "Ahmed's graduation day"),
    ('11-grandpa-and-sara.jpg', 'جدّو مع حفيدته سارة'),
    ('12-mohammed-garden.jpg', 'Mohammed in our garden'),
  ];

  /// The seed's memory ID for the photo with this `manual_order` (1 to 12):
  /// `memory_id(n)` in `scripts/seed.py`.
  static String memoryId(int order) =>
      'a1b2c3d4-0000-0000-0000-${(100 + order).toString().padLeft(12, '0')}';

  /// ID of the made-up session at [index] (0 is the newest).
  static String sessionId(int index) =>
      '00000000-0000-4000-8000-${(0x200 + index).toRadixString(16).padLeft(12, '0')}';

  /// Sessions saved with [saveSession] while the app runs (kept in memory
  /// only), as the `POST /sessions` bodies that were sent.
  final _saved = <String, Map<String, Object?>>{};

  @override
  Future<Object?> getPatient(String patientId) async {
    await Future<void>.delayed(latency);
    _checkPatient(patientId);
    return _json({
      'patient_id': patientId,
      'name': _patientName,
      'birth_date': _birthDate,
    });
  }

  @override
  Future<Object?> getSessionPhotos(String patientId) async {
    await Future<void>.delayed(latency);
    _checkPatient(patientId);
    return _json({
      'patient_id': patientId,
      'memories': [
        for (var order = 1; order <= _photos.length; order++)
          {
            'memory_id': memoryId(order),
            'description': _photos[order - 1].$2,
            'image_url': _imageUrl(order),
            'manual_order': order,
          },
      ],
    });
  }

  @override
  Future<Object?> getSessions(String patientId, {int limit = 20}) async {
    await Future<void>.delayed(latency);
    if (limit < 1 || limit > 100) {
      throw _error(422, 'validation_error', 'limit must be 1 to 100');
    }
    _checkPatient(patientId);
    final sessions = _allSessions()
      // Newest first, like the server.
      ..sort(
        (a, b) =>
            DateTime.parse(b['start_time']! as String)
                .compareTo(DateTime.parse(a['start_time']! as String)),
      );
    return _json({
      'patient_id': patientId,
      'sessions': [for (final s in sessions.take(limit)) _card(s)],
    });
  }

  @override
  Future<Object?> getSession(String sessionId) async {
    await Future<void>.delayed(latency);
    if (!_isUuid(sessionId)) {
      throw _error(422, 'validation_error', 'session_id is not a UUID');
    }
    for (final session in _allSessions()) {
      if (session['session_id'] == sessionId) return _json(_detail(session));
    }
    throw _error(404, 'session_not_found', 'Session not found');
  }

  @override
  Future<void> saveSession(Map<String, Object?> body) async {
    await Future<void>.delayed(latency);
    // Like the server: shape first (422), then the database checks.
    final copy = jsonDecode(jsonEncode(body)) as Map<String, Object?>;
    final wrong = validateSessionCreate(copy);
    if (wrong.isNotEmpty) {
      throw _error(422, 'validation_error', 'Request is not valid: $wrong');
    }
    _checkPatient(copy['patient_id']! as String);
    for (final m in _memoriesOf(copy)) {
      if (_photoIndex(m['memory_id']! as String) == null) {
        throw _error(422, 'memory_not_found', 'Memory not found');
      }
    }
    final id = copy['session_id']! as String;
    final existing = _saved[id];
    if (existing != null && existing['patient_id'] != copy['patient_id']) {
      throw _error(
        409,
        'session_conflict',
        'Session saved for another patient',
      );
    }
    // Sending the same session again saves nothing new (UC-13 A6). The
    // server answers `{"session_id": ...}`, which the app doesn't need.
    _saved.putIfAbsent(id, () => copy);
  }

  // ---------- POST /sessions checks ----------

  static const _sessionKeys = {
    'session_id': true, // true: required
    'patient_id': true,
    'start_time': true,
    'end_time': true,
    'planned_duration': false,
    'actual_duration': true,
    'status': true,
    'session_memories': true,
  };
  static const _memoryKeys = {
    'memory_id': true,
    'display_order': true,
    'shown_at': true,
    'reaction': false,
  };
  static const _reactionKeys = {
    'emotion_type': true,
    'confidence_score': false,
    'model_version': true,
    'recorded_at': true,
  };
  static const _emotionTypes = {'positive', 'neutral', 'negative', 'unknown'};
  static const _finishedStatuses = {'completed', 'ended_early'};

  /// Checks a `POST /sessions` body like the server's `SessionCreate` model
  /// (`extra="forbid"`). Returns the wrong fields as dotted paths (list
  /// positions from 0), the same way the server's `validation_error` lists
  /// them; empty when the body is valid.
  ///
  /// One rule is stricter than the server: times must be UTC ending in `Z`
  /// (the server also takes other zones), because that is what the app
  /// sends.
  static List<String> validateSessionCreate(Object? body) {
    final wrong = <String>[];
    if (body is! Map<String, Object?>) return const ['body'];
    _checkKeys(body, _sessionKeys, '', wrong);

    void check(bool ok, String path) {
      if (!ok) wrong.add(path);
    }

    check(_isUuid(body['session_id']), 'session_id');
    check(_isUuid(body['patient_id']), 'patient_id');
    final start = _utc(body['start_time']);
    final end = _utc(body['end_time']);
    check(start != null, 'start_time');
    check(end != null && (start == null || end.isAfter(start)), 'end_time');
    final planned = body['planned_duration'];
    check(
      planned == null || (planned is int && planned >= 0),
      'planned_duration',
    );
    final actual = body['actual_duration'];
    check(actual is int && actual >= 0, 'actual_duration');
    check(_finishedStatuses.contains(body['status']), 'status');

    final memories = body['session_memories'];
    if (memories is! List<Object?>) {
      if (body.containsKey('session_memories')) wrong.add('session_memories');
      return wrong;
    }
    final ids = <Object?>{};
    final orders = <Object?>{};
    for (final (i, item) in memories.indexed) {
      final path = 'session_memories.$i';
      if (item is! Map<String, Object?>) {
        wrong.add(path);
        continue;
      }
      _checkKeys(item, _memoryKeys, '$path.', wrong);
      check(_isUuid(item['memory_id']), '$path.memory_id');
      final order = item['display_order'];
      check(order is int && order >= 1, '$path.display_order');
      check(_utc(item['shown_at']) != null, '$path.shown_at');
      // A photo or a display_order shown twice.
      check(ids.add(item['memory_id']), 'session_memories');
      check(orders.add(order), 'session_memories');

      final reaction = item['reaction'];
      if (reaction == null) continue;
      if (reaction is! Map<String, Object?>) {
        wrong.add('$path.reaction');
        continue;
      }
      final r = '$path.reaction';
      _checkKeys(reaction, _reactionKeys, '$r.', wrong);
      check(
        _emotionTypes.contains(reaction['emotion_type']),
        '$r.emotion_type',
      );
      final score = reaction['confidence_score'];
      check(
        score == null || (score is num && score >= 0 && score <= 1),
        '$r.confidence_score',
      );
      final version = reaction['model_version'];
      check(
        version is String && version.isNotEmpty && version.length <= 20,
        '$r.model_version',
      );
      check(_utc(reaction['recorded_at']) != null, '$r.recorded_at');
    }
    return wrong;
  }

  /// Unknown keys and missing required keys.
  static void _checkKeys(
    Map<String, Object?> json,
    Map<String, bool> allowed,
    String prefix,
    List<String> wrong,
  ) {
    for (final key in json.keys) {
      if (!allowed.containsKey(key)) wrong.add('$prefix$key');
    }
    for (final MapEntry(:key, value: required) in allowed.entries) {
      if (required && !json.containsKey(key)) wrong.add('$prefix$key');
    }
  }

  static final _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static bool _isUuid(Object? value) =>
      value is String && _uuidPattern.hasMatch(value);

  static final _utcPattern = RegExp(
    r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?Z$',
  );

  /// The time, if [value] is an ISO 8601 UTC time ending in `Z`.
  static DateTime? _utc(Object? value) {
    if (value is! String || !_utcPattern.hasMatch(value)) return null;
    return DateTime.tryParse(value);
  }

  // ---------- stored sessions and the responses built from them ----------

  /// Every session, as the `POST /sessions` body it was saved from: the
  /// made-up history plus the sessions saved while the app runs.
  List<Map<String, Object?>> _allSessions() => [
    ..._saved.values,
    ..._history(_clock().toUtc()),
  ];

  static List<Map<String, Object?>> _memoriesOf(Map<String, Object?> s) =>
      (s['session_memories']! as List<Object?>).cast<Map<String, Object?>>();

  static String? _emotionOf(Map<String, Object?> memory) => switch (memory) {
    {'reaction': {'emotion_type': final String type}} => type,
    _ => null,
  };

  /// The counts the server works out: a photo with `reaction: null` counts
  /// in `photos_shown` only.
  static Map<String, Object?> _counts(Map<String, Object?> session) {
    final memories = _memoriesOf(session);
    int count(String type) =>
        memories.where((m) => _emotionOf(m) == type).length;
    return {
      'photos_shown': memories.length,
      'positive_count': count('positive'),
      'neutral_count': count('neutral'),
      'negative_count': count('negative'),
      'unknown_count': count('unknown'),
    };
  }

  /// One item of `GET /patients/{patient_id}/sessions` (`SessionCard`).
  static Map<String, Object?> _card(Map<String, Object?> session) => {
    'session_id': session['session_id'],
    'start_time': session['start_time'],
    'actual_duration': session['actual_duration'],
    'status': session['status'],
    ..._counts(session),
  };

  /// `GET /sessions/{session_id}` (`SessionDetail`).
  Map<String, Object?> _detail(Map<String, Object?> session) {
    final counts = _counts(session);
    final positive = counts['positive_count']! as int;
    final read =
        positive +
        (counts['neutral_count']! as int) +
        (counts['negative_count']! as int);
    final memories = [..._memoriesOf(session)]
      ..sort(
        (a, b) =>
            (a['display_order']! as int).compareTo(b['display_order']! as int),
      );
    return {
      'session_id': session['session_id'],
      'patient_id': session['patient_id'],
      'start_time': session['start_time'],
      'end_time': session['end_time'],
      'actual_duration': session['actual_duration'],
      'status': session['status'],
      ...counts,
      'percent_positive': read == 0 ? 0 : (positive * 100 / read).round(),
      'memories': [
        for (final m in memories)
          {
            'memory_id': m['memory_id'],
            'description': _photos[_photoIndex(m['memory_id']! as String)!].$2,
            'image_url': _imageUrl(_photoIndex(m['memory_id']! as String)! + 1),
            'display_order': m['display_order'],
            'shown_at': m['shown_at'],
            'reaction': switch (m['reaction']) {
              final Map<String, Object?> r => {
                'emotion_type': r['emotion_type'],
                'confidence_score': r['confidence_score'],
                'model_version': r['model_version'],
                'recorded_at': r['recorded_at'],
              },
              _ => null,
            },
          },
      ],
    };
  }

  /// The made-up history, newest first, as the `POST /sessions` bodies that
  /// would have saved it.
  List<Map<String, Object?>> _history(DateTime now) {
    // (days ago, hour, minute, seconds on screen, positive, neutral, unknown,
    // no reaction, status). Sprint 1 never produces "negative".
    const rows = [
      (1, 10, 30, 905, 7, 3, 0, 0, 'completed'),
      (8, 11, 0, 720, 5, 3, 0, 0, 'completed'),
      (15, 9, 40, 610, 4, 4, 0, 1, 'completed'),
      (22, 10, 15, 540, 5, 2, 1, 0, 'completed'),
      (29, 16, 5, 300, 2, 3, 0, 0, 'ended_early'),
      (36, 10, 0, 660, 4, 4, 0, 0, 'completed'),
      (50, 11, 20, 600, 3, 4, 1, 1, 'completed'),
      (64, 9, 50, 480, 2, 4, 0, 0, 'completed'),
    ];
    return [
      for (final (index, row) in rows.indexed)
        () {
          final (daysAgo, hour, minute, seconds, pos, neu, unk, none, status) =
              row;
          final day = now.subtract(Duration(days: daysAgo));
          final start = DateTime.utc(
            day.year,
            day.month,
            day.day,
            hour,
            minute,
          );
          // One reaction (or none) per photo, mixed in a fixed (seeded) order
          // so every run looks the same.
          final reactions = <String?>[
            ...List.filled(pos, 'positive'),
            ...List.filled(neu, 'neutral'),
            ...List.filled(unk, 'unknown'),
            ...List.filled(none, null),
          ]..shuffle(Random(index));
          final shown = reactions.length;

          // Photos stay on screen 30–45 s; the times add up to the duration.
          final weights = [
            for (var k = 0; k < shown; k++) 30 + (k * 5 + index) % 16,
          ];
          final total = weights.fold(0, (a, b) => a + b);
          var shownAt = start;
          final memories = <Map<String, Object?>>[];
          for (var k = 0; k < shown; k++) {
            final onScreen = Duration(
              seconds: (seconds * weights[k] / total).round(),
            );
            final reaction = reactions[k];
            memories.add({
              'memory_id': memoryId((k + index * 3) % _photos.length + 1),
              'display_order': k + 1,
              'shown_at': _iso(shownAt),
              'reaction': reaction == null
                  ? null
                  : {
                      'emotion_type': reaction,
                      'confidence_score': null,
                      'model_version': 'smile-v1',
                      'recorded_at': _iso(
                        shownAt.add(Duration(seconds: onScreen.inSeconds ~/ 2)),
                      ),
                    },
            });
            shownAt = shownAt.add(onScreen);
          }
          return <String, Object?>{
            'session_id': sessionId(index),
            'patient_id': patientId,
            'start_time': _iso(start),
            'end_time': _iso(start.add(Duration(seconds: seconds))),
            'planned_duration': null,
            'actual_duration': seconds,
            'status': status,
            'session_memories': memories,
          };
        }(),
    ];
  }

  static int? _photoIndex(String memoryId) {
    for (var i = 0; i < _photos.length; i++) {
      if (MockPatientApi.memoryId(i + 1) == memoryId) return i;
    }
    return null;
  }

  /// `MEDIA_BASE_URL` + the file name, as the server builds it.
  static String _imageUrl(int order) =>
      '${AppConfig.apiUrl}/media/${Uri.encodeComponent(_photos[order - 1].$1)}';

  void _checkPatient(String patientId) {
    if (!_isUuid(patientId)) {
      throw _error(422, 'validation_error', 'patient_id is not a UUID');
    }
    if (patientId != MockPatientApi.patientId) {
      throw _error(404, 'patient_not_found', 'Patient not found');
    }
  }

  /// The contract's error shape, read the same way as a real error.
  static ApiException _error(int status, String code, String message) =>
      ApiException.fromJson(
        _json({
          'error': {'code': code, 'message': message},
        }),
        statusCode: status,
      );

  static Object? _json(Object? value) => jsonDecode(jsonEncode(value));

  /// `2026-12-10T10:00:05Z`, the contract's time format.
  static String _iso(DateTime utc) =>
      '${utc.toUtc().toIso8601String().split('.').first}Z';
}
