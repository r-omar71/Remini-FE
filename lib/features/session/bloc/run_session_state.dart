part of 'run_session_bloc.dart';

enum RunSessionPhase {
  loading,

  /// The patient has no approved photos (UC-13 A1).
  noPhotos,
  failure,
  running,
  paused,

  /// Paused while the "End this session?" card is open.
  confirmingEnd,
  finished,
}

enum SaveStatus { idle, saving, saved, failed }

final class RunSessionState extends Equatable {
  const RunSessionState({
    this.phase = RunSessionPhase.loading,
    this.patientName = '',
    this.photos = const [],
    this.shown = const [],
    this.elapsed = Duration.zero,
    this.photoElapsed = Duration.zero,
    this.plannedDuration = AppConfig.sessionDuration,
    this.camera = const CameraReading.none(),
    this.controlsVisible = true,
    this.startTime,
    this.record,
    this.saveStatus = SaveStatus.idle,
    this.errorCode,
  });

  final RunSessionPhase phase;
  final String patientName;

  /// Every photo planned for the session, in order.
  final List<SessionPhoto> photos;

  /// Photos shown so far with their reactions; the last one is on screen.
  final List<ShownPhoto> shown;

  /// Time on screen so far, pauses not counted.
  final Duration elapsed;

  /// How long the current photo has been on screen.
  final Duration photoElapsed;
  final Duration plannedDuration;
  final CameraReading camera;
  final bool controlsVisible;
  final DateTime? startTime;

  /// The finished session, once [phase] is finished.
  final SessionRecord? record;
  final SaveStatus saveStatus;
  final String? errorCode;

  int get currentIndex => shown.isEmpty ? 0 : shown.length - 1;

  SessionPhoto? get currentPhoto =>
      photos.isEmpty ? null : photos[currentIndex];

  /// Each photo gets an equal share of the session time.
  Duration get perPhoto => photos.isEmpty
      ? plannedDuration
      : Duration(seconds: plannedDuration.inSeconds ~/ photos.length);

  /// 0–1, for the timer bar and the paused ring.
  double get progress => plannedDuration.inSeconds == 0
      ? 0
      : (elapsed.inSeconds / plannedDuration.inSeconds).clamp(0, 1);

  RunSessionState copyWith({
    RunSessionPhase? phase,
    String? patientName,
    List<SessionPhoto>? photos,
    List<ShownPhoto>? shown,
    Duration? elapsed,
    Duration? photoElapsed,
    CameraReading? camera,
    bool? controlsVisible,
    DateTime? startTime,
    SessionRecord? record,
    SaveStatus? saveStatus,
    String? errorCode,
  }) => RunSessionState(
    phase: phase ?? this.phase,
    patientName: patientName ?? this.patientName,
    photos: photos ?? this.photos,
    shown: shown ?? this.shown,
    elapsed: elapsed ?? this.elapsed,
    photoElapsed: photoElapsed ?? this.photoElapsed,
    plannedDuration: plannedDuration,
    camera: camera ?? this.camera,
    controlsVisible: controlsVisible ?? this.controlsVisible,
    startTime: startTime ?? this.startTime,
    record: record ?? this.record,
    saveStatus: saveStatus ?? this.saveStatus,
    errorCode: errorCode ?? this.errorCode,
  );

  @override
  List<Object?> get props => [
    phase,
    patientName,
    photos,
    shown,
    elapsed,
    photoElapsed,
    plannedDuration,
    camera,
    controlsVisible,
    startTime,
    record,
    saveStatus,
    errorCode,
  ];
}
