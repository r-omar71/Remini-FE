import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/reaction_label.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/models/session_photo.dart';
import 'package:remini/features/session/models/session_record.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';

part 'run_session_event.dart';
part 'run_session_state.dart';

/// Runs one session: shows the photos one by one, each for an equal share of
/// the session time, collects the reactions the camera reads, and saves the
/// session at the end (completed) or when the caregiver ends it early.
///
/// There is no next/previous: the caregiver can only pause, resume and end
/// (FR-35).
class RunSessionBloc extends Bloc<RunSessionEvent, RunSessionState> {
  RunSessionBloc({
    required this._sessions,
    required this._patients,
    required this._camera,
    this._patientId = AppConfig.testPatientId,
    Duration plannedDuration = AppConfig.sessionDuration,
    DateTime Function()? clock,
    Stream<void> Function()? ticks,
  }) : _clock = clock ?? DateTime.now,
       _ticks = ticks ?? _everySecond,
       super(RunSessionState(plannedDuration: plannedDuration)) {
    on<RunSessionStarted>(_onStarted);
    on<RunSessionTicked>(_onTicked);
    on<RunSessionReactionRead>(_onReactionRead);
    on<RunSessionCameraChanged>(
      (event, emit) => emit(state.copyWith(camera: event.reading)),
    );
    on<RunSessionControlsToggled>(
      (event, emit) =>
          emit(state.copyWith(controlsVisible: !state.controlsVisible)),
    );
    on<RunSessionPausePressed>(_onPausePressed);
    on<RunSessionResumePressed>(_onResumePressed);
    on<RunSessionEndPressed>(_onEndPressed);
    on<RunSessionEndConfirmed>(
      (event, emit) => _finish(emit, SessionStatus.endedEarly),
    );
    on<RunSessionSaveRetried>((event, emit) => _save(emit));
  }

  final SessionRepository _sessions;
  final PatientRepository _patients;
  final CameraService _camera;
  final String _patientId;
  final DateTime Function() _clock;
  final Stream<void> Function() _ticks;

  final _subscriptions = <StreamSubscription<Object?>>[];
  StreamSubscription<void>? _ticker;

  static Stream<void> _everySecond() =>
      Stream<void>.periodic(const Duration(seconds: 1));

  Future<void> _onStarted(
    RunSessionStarted event,
    Emitter<RunSessionState> emit,
  ) async {
    emit(state.copyWith(phase: RunSessionPhase.loading));
    try {
      final (patient, photos) = await (
        _patients.getPatient(_patientId),
        _sessions.getSessionPhotos(_patientId),
      ).wait;
      if (photos.isEmpty) {
        emit(state.copyWith(phase: RunSessionPhase.noPhotos));
        return;
      }
      final now = _clock();
      emit(
        state.copyWith(
          phase: RunSessionPhase.running,
          patientName: patient.name,
          photos: photos,
          startTime: now,
          shown: [
            ShownPhoto(
              memoryId: photos.first.memoryId,
              displayOrder: 1,
              shownAt: now,
            ),
          ],
        ),
      );
      _ticker = _ticks().listen((_) => add(const RunSessionTicked()));
      await _startCamera();
    } on ParallelWaitError<
      (Object?, Object?),
      (AsyncError?, AsyncError?)
    > catch (e) {
      final error = e.errors.$1?.error ?? e.errors.$2?.error;
      emit(
        state.copyWith(
          phase: RunSessionPhase.failure,
          errorCode: error is ApiException
              ? error.code
              : ApiException.unknownCode,
        ),
      );
    }
  }

  Future<void> _onTicked(
    RunSessionTicked event,
    Emitter<RunSessionState> emit,
  ) async {
    if (state.phase != RunSessionPhase.running) return;
    const second = Duration(seconds: 1);
    final elapsed = state.elapsed + second;
    final photoElapsed = state.photoElapsed + second;
    final isLast = state.currentIndex == state.photos.length - 1;

    if (elapsed >= state.plannedDuration ||
        (isLast && photoElapsed >= state.perPhoto)) {
      emit(state.copyWith(elapsed: elapsed, photoElapsed: photoElapsed));
      await _finish(emit, SessionStatus.completed);
      return;
    }
    if (photoElapsed >= state.perPhoto) {
      final next = state.photos[state.currentIndex + 1];
      emit(
        state.copyWith(
          elapsed: elapsed,
          photoElapsed: Duration.zero,
          shown: [
            ...state.shown,
            ShownPhoto(
              memoryId: next.memoryId,
              displayOrder: state.shown.length + 1,
              shownAt: _clock(),
            ),
          ],
        ),
      );
      return;
    }
    emit(state.copyWith(elapsed: elapsed, photoElapsed: photoElapsed));
  }

  void _onReactionRead(
    RunSessionReactionRead event,
    Emitter<RunSessionState> emit,
  ) {
    if (state.phase != RunSessionPhase.running || state.shown.isEmpty) return;
    final reaction = RecordedReaction(label: event.label, recordedAt: _clock());
    emit(
      state.copyWith(
        shown: [
          ...state.shown.sublist(0, state.shown.length - 1),
          state.shown.last.withReaction(reaction),
        ],
      ),
    );
  }

  Future<void> _onPausePressed(
    RunSessionPausePressed event,
    Emitter<RunSessionState> emit,
  ) async {
    if (state.phase != RunSessionPhase.running) return;
    emit(state.copyWith(phase: RunSessionPhase.paused));
    await _stopCamera();
  }

  Future<void> _onResumePressed(
    RunSessionResumePressed event,
    Emitter<RunSessionState> emit,
  ) async {
    if (state.phase != RunSessionPhase.paused &&
        state.phase != RunSessionPhase.confirmingEnd) {
      return;
    }
    emit(state.copyWith(phase: RunSessionPhase.running));
    await _startCamera();
  }

  Future<void> _onEndPressed(
    RunSessionEndPressed event,
    Emitter<RunSessionState> emit,
  ) async {
    if (state.phase != RunSessionPhase.running &&
        state.phase != RunSessionPhase.paused) {
      return;
    }
    emit(state.copyWith(phase: RunSessionPhase.confirmingEnd));
    await _stopCamera();
  }

  Future<void> _finish(
    Emitter<RunSessionState> emit,
    SessionStatus status,
  ) async {
    if (state.phase == RunSessionPhase.finished) return;
    // Not awaited: the summary shows right away while the clock and camera
    // shut down in the background.
    unawaited(_ticker?.cancel());
    _ticker = null;
    unawaited(_stopCamera());
    final record = SessionRecord(
      sessionId: _sessions.newSessionId(),
      patientId: _patientId,
      startTime: state.startTime ?? _clock(),
      endTime: _clock(),
      plannedDuration: state.plannedDuration,
      actualDuration: state.elapsed,
      status: status,
      shownPhotos: state.shown,
      modelVersion: _camera.modelVersion,
    );
    emit(state.copyWith(phase: RunSessionPhase.finished, record: record));
    await _save(emit);
  }

  Future<void> _save(Emitter<RunSessionState> emit) async {
    final record = state.record;
    if (record == null || state.saveStatus == SaveStatus.saving) return;
    emit(state.copyWith(saveStatus: SaveStatus.saving));
    try {
      await _sessions.saveSession(record);
      emit(state.copyWith(saveStatus: SaveStatus.saved));
    } on Object catch (error) {
      emit(
        state.copyWith(
          saveStatus: SaveStatus.failed,
          errorCode: error is ApiException
              ? error.code
              : ApiException.unknownCode,
        ),
      );
    }
  }

  Future<void> _startCamera() async {
    await _stopCamera();
    _subscriptions
      ..add(_camera.readings.listen((r) => add(RunSessionCameraChanged(r))))
      ..add(_camera.reactions.listen((l) => add(RunSessionReactionRead(l))));
    await _camera.start(this);
  }

  Future<void> _stopCamera() async {
    // Copied and cleared first: a second stop can start while this one waits.
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    for (final s in subscriptions) {
      await s.cancel();
    }
    await _camera.stop(this);
  }

  @override
  Future<void> close() async {
    await _ticker?.cancel();
    await _stopCamera();
    return super.close();
  }
}
