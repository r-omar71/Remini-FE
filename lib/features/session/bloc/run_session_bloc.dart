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
    this._photoDuration = AppConfig.photoDuration,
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
    on<RunSessionViewSwapped>(
      (event, emit) =>
          emit(state.copyWith(cameraFocused: !state.cameraFocused)),
    );
    on<RunSessionPausePressed>(_onPausePressed);
    on<RunSessionResumePressed>(_onResumePressed);
    on<RunSessionEndPressed>(_onEndPressed);
    on<RunSessionEndConfirmed>(
      (event, emit) => _finish(emit, SessionStatus.endedEarly),
    );
    on<RunSessionSaveRetried>((event, emit) => _save(emit));
    on<_CameraFailed>(_onCameraFailed);
  }

  final SessionRepository _sessions;
  final PatientRepository _patients;
  final CameraService _camera;
  final String _patientId;

  /// When set, each photo gets this long and the session lasts
  /// photos x this (see [AppConfig.photoDuration]).
  final Duration? _photoDuration;
  final DateTime Function() _clock;
  final Stream<void> Function() _ticks;

  final _subscriptions = <StreamSubscription<Object?>>[];
  StreamSubscription<void>? _ticker;

  /// Camera starts and stops run one after another, in this queue, so a
  /// quick pause and resume can't leave the camera in the wrong state.
  Future<void> _cameraQueue = Future<void>.value();
  bool _holdsCamera = false;

  /// Set at the start of [close], before the bloc counts as closed, so work
  /// that finishes late (loading, a camera start) knows to stop.
  bool _closing = false;

  /// Where "keep going" on the End session card returns to.
  RunSessionPhase _phaseBeforeEnd = RunSessionPhase.running;

  static Stream<void> _everySecond() =>
      Stream<void>.periodic(const Duration(seconds: 1));

  Future<void> _onStarted(
    RunSessionStarted event,
    Emitter<RunSessionState> emit,
  ) async {
    emit(
      state.copyWith(phase: RunSessionPhase.loading, clearCameraFailure: true),
    );
    // Take the camera now, while the camera check still holds it, so it
    // stays on through the hand-over instead of going off while loading.
    // Not awaited: the photos load while the camera opens.
    unawaited(_syncCamera());
    try {
      final (patient, photos) = await (
        _patients.getPatient(_patientId),
        _sessions.getSessionPhotos(_patientId),
      ).wait;
      // The caregiver may have left while it loaded.
      if (_closing) return;
      if (photos.isEmpty) {
        emit(state.copyWith(phase: RunSessionPhase.noPhotos));
        await _syncCamera();
        return;
      }
      final now = _clock();
      emit(
        state.copyWith(
          phase: RunSessionPhase.running,
          patientName: patient.name,
          photos: photos,
          plannedDuration: _photoDuration == null
              ? null
              : _photoDuration * photos.length,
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
      unawaited(_ticker?.cancel());
      _ticker = _ticks().listen((_) {
        if (!isClosed) add(const RunSessionTicked());
      });
      await _syncCamera();
    } on Object catch (e) {
      if (_closing) return;
      final error = switch (e) {
        ParallelWaitError<Object?, (AsyncError?, AsyncError?)>(:final errors) =>
          errors.$1?.error ?? errors.$2?.error,
        _ => e,
      };
      emit(
        state.copyWith(
          phase: RunSessionPhase.failure,
          errorCode: error is ApiException
              ? error.code
              : ApiException.unknownCode,
        ),
      );
      await _syncCamera();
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
          state.shown.last.withReading(reaction),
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
    await _syncCamera();
  }

  Future<void> _onResumePressed(
    RunSessionResumePressed event,
    Emitter<RunSessionState> emit,
  ) async {
    final RunSessionPhase next;
    switch (state.phase) {
      case RunSessionPhase.paused:
        next = RunSessionPhase.running;
      case RunSessionPhase.confirmingEnd:
        // Back to how it was before the card opened: paused stays paused.
        next = _phaseBeforeEnd;
      default:
        return;
    }
    emit(
      next == RunSessionPhase.running
          // Resuming also retries a camera that failed earlier.
          ? state.copyWith(phase: next, clearCameraFailure: true)
          : state.copyWith(phase: next),
    );
    await _syncCamera();
  }

  Future<void> _onEndPressed(
    RunSessionEndPressed event,
    Emitter<RunSessionState> emit,
  ) async {
    if (state.phase != RunSessionPhase.running &&
        state.phase != RunSessionPhase.paused) {
      return;
    }
    _phaseBeforeEnd = state.phase;
    emit(state.copyWith(phase: RunSessionPhase.confirmingEnd));
    await _syncCamera();
  }

  /// The camera couldn't start, or stopped by itself. The session goes on
  /// without it (no reactions are read); resuming after a pause retries.
  Future<void> _onCameraFailed(
    _CameraFailed event,
    Emitter<RunSessionState> emit,
  ) async {
    emit(
      state.copyWith(
        cameraFailure: event.failure,
        camera: const CameraReading.none(),
      ),
    );
    await _syncCamera();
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
    unawaited(_syncCamera());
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

  /// The session holds the camera while loading (for the hand-over from the
  /// camera check) and while running, unless the camera failed.
  bool get _wantsCamera =>
      !_closing &&
      state.cameraFailure == null &&
      (state.phase == RunSessionPhase.loading ||
          state.phase == RunSessionPhase.running);

  /// Turns the camera on or off to match the current phase. Queued, and each
  /// step reads the phase when it runs, so the last change always wins.
  Future<void> _syncCamera() => _cameraQueue = _cameraQueue.then((_) async {
    final want = _wantsCamera;
    if (want == _holdsCamera) return;
    if (want) {
      _subscriptions
        ..add(
          _camera.readings.listen(
            (r) => add(RunSessionCameraChanged(r)),
            onError: (Object error) {
              // Only a CameraServiceException means the camera stopped.
              if (error is CameraServiceException) {
                add(_CameraFailed(error.failure));
              }
            },
          ),
        )
        ..add(_camera.reactions.listen((l) => add(RunSessionReactionRead(l))));
      try {
        await _camera.start(this);
        _holdsCamera = true;
      } on Object catch (error) {
        await _cancelSubscriptions();
        if (!_closing) {
          add(
            _CameraFailed(
              error is CameraServiceException
                  ? error.failure
                  : CameraFailure.unknown,
            ),
          );
        }
      }
    } else {
      _holdsCamera = false;
      await _cancelSubscriptions();
      await _camera.stop(this);
    }
  });

  Future<void> _cancelSubscriptions() async {
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    for (final s in subscriptions) {
      await s.cancel();
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _ticker?.cancel();
    _ticker = null;
    await _syncCamera();
    return super.close();
  }
}
