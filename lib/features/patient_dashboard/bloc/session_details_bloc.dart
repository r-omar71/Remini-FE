import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/patient.dart';
import 'package:remini/features/patient_dashboard/models/session_details.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';

part 'session_details_event.dart';
part 'session_details_state.dart';

/// State of one session's details (screen 1b).
class SessionDetailsBloc
    extends Bloc<SessionDetailsEvent, SessionDetailsState> {
  SessionDetailsBloc(
    this._repository, {
    required this.sessionId,
    this.patientId = AppConfig.testPatientId,
  }) : super(const SessionDetailsState()) {
    on<SessionDetailsStarted>(_onStarted);
  }

  final PatientRepository _repository;
  final String sessionId;

  /// Sprint 1: always the seeded test patient.
  final String patientId;

  Future<void> _onStarted(
    SessionDetailsStarted event,
    Emitter<SessionDetailsState> emit,
  ) async {
    emit(state.copyWith(status: SessionDetailsStatus.loading));
    try {
      final (patient, details) = await (
        _repository.getPatient(patientId),
        _repository.getSessionDetails(sessionId),
      ).wait;
      emit(
        state.copyWith(
          status: SessionDetailsStatus.success,
          patient: patient,
          details: details,
        ),
      );
    } on ParallelWaitError<dynamic, dynamic> catch (e) {
      emit(_failure(_firstApiCode(e.errors)));
    } on ApiException catch (e) {
      emit(_failure(e.code));
    }
  }

  SessionDetailsState _failure(String code) =>
      state.copyWith(status: SessionDetailsStatus.failure, errorCode: code);

  static String _firstApiCode(Object? errors) {
    if (errors case (final Object? a, final Object? b)) {
      for (final error in [b, a]) {
        if (error case AsyncError(error: final ApiException api)) {
          return api.code;
        }
      }
    }
    return ApiException.unknownCode;
  }
}
