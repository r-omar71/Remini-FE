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
    this.cameraFailure,
    this.controlsVisible = true,
    this.cameraFocused = false,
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

  /// Set when the camera couldn't start or stopped during the session. The
  /// photos carry on, but no reactions are read until it's back.
  final CameraFailure? cameraFailure;
  final bool controlsVisible;

  /// Whether the live camera and the reaction analytics fill the screen,
  /// with the photo in the corner card instead. For showing the jury how
  /// reactions are read; the patient-facing view is the photo.
  final bool cameraFocused;

  /// Whether the camera view is actually the big one: it falls back to the
  /// photo while the camera isn't working.
  bool get showsCameraLarge => cameraFocused && cameraFailure == null;
  final DateTime? startTime;

  /// The finished session, once [phase] is finished.
  final SessionRecord? record;
  final SaveStatus saveStatus;
  final String? errorCode;

  /// Whether the caregiver can leave without losing anything: before the
  /// session starts, or once it's finished and saved.
  bool get canLeave => switch (phase) {
    RunSessionPhase.loading ||
    RunSessionPhase.noPhotos ||
    RunSessionPhase.failure => true,
    RunSessionPhase.finished => saveStatus == SaveStatus.saved,
    _ => false,
  };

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
    Duration? plannedDuration,
    CameraReading? camera,
    CameraFailure? cameraFailure,
    bool clearCameraFailure = false,
    bool? controlsVisible,
    bool? cameraFocused,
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
    plannedDuration: plannedDuration ?? this.plannedDuration,
    camera: camera ?? this.camera,
    cameraFailure: clearCameraFailure
        ? null
        : cameraFailure ?? this.cameraFailure,
    controlsVisible: controlsVisible ?? this.controlsVisible,
    cameraFocused: cameraFocused ?? this.cameraFocused,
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
    cameraFailure,
    controlsVisible,
    cameraFocused,
    startTime,
    record,
    saveStatus,
    errorCode,
  ];
}
