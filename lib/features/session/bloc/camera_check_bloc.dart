import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/features/session/models/camera_reading.dart';
import 'package:remini/features/session/repository/camera_service.dart';

part 'camera_check_event.dart';
part 'camera_check_state.dart';

/// Camera check before a session: shows what the camera sees and which of
/// the four checks (face, distance, lighting, holding still) are good.
class CameraCheckBloc extends Bloc<CameraCheckEvent, CameraCheckState> {
  CameraCheckBloc(this._camera) : super(const CameraCheckState()) {
    on<CameraCheckStarted>((event, emit) => _start(emit));
    on<CameraCheckRetried>((event, emit) => _start(emit));
    on<_ReadingReceived>((event, emit) {
      if (state.failure == null) emit(CameraCheckState(reading: event.reading));
    });
    on<_CameraFailed>(
      (event, emit) => emit(CameraCheckState(failure: event.failure)),
    );
  }

  final CameraService _camera;
  StreamSubscription<CameraReading>? _readings;

  Future<void> _start(Emitter<CameraCheckState> emit) async {
    emit(const CameraCheckState());
    await _readings?.cancel();
    // Listen first: readings is a broadcast stream, and the camera may send
    // its first reading before start() returns.
    _readings = _camera.readings.listen(
      (reading) => add(_ReadingReceived(reading)),
      onError: (Object error) {
        // Only a CameraServiceException means the camera stopped.
        if (error is CameraServiceException) add(_CameraFailed(error.failure));
      },
    );
    try {
      await _camera.start(this);
    } on CameraServiceException catch (e) {
      emit(CameraCheckState(failure: e.failure));
    } on Object {
      emit(const CameraCheckState(failure: CameraFailure.unknown));
    }
  }

  @override
  Future<void> close() async {
    await _readings?.cancel();
    await _camera.stop(this);
    return super.close();
  }
}
