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
    on<CameraCheckStarted>(_onStarted);
  }

  final CameraService _camera;

  Future<void> _onStarted(
    CameraCheckStarted event,
    Emitter<CameraCheckState> emit,
  ) async {
    final readings = _camera.readings;
    await _camera.start(this);
    await emit.forEach(
      readings,
      onData: (reading) => CameraCheckState(reading: reading),
    );
  }

  @override
  Future<void> close() async {
    await _camera.stop(this);
    return super.close();
  }
}
