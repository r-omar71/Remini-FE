import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/patient.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/models/sessions_filter.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';

part 'all_sessions_event.dart';
part 'all_sessions_state.dart';

/// State of the All sessions screen (opened from "Show all").
class AllSessionsBloc extends Bloc<AllSessionsEvent, AllSessionsState> {
  AllSessionsBloc(this._repository, {this.patientId = AppConfig.testPatientId})
    : super(const AllSessionsState()) {
    on<AllSessionsStarted>(_onStarted);
    on<AllSessionsFilterChanged>(
      (event, emit) => emit(state.copyWith(filter: event.filter)),
    );
  }

  final PatientRepository _repository;

  /// Sprint 1: always the seeded test patient.
  final String patientId;

  Future<void> _onStarted(
    AllSessionsStarted event,
    Emitter<AllSessionsState> emit,
  ) async {
    emit(state.copyWith(status: AllSessionsStatus.loading));
    try {
      final (patient, sessions) = await (
        _repository.getPatient(patientId),
        _repository.getSessions(patientId, limit: AppConfig.allSessionsLimit),
      ).wait;
      emit(
        state.copyWith(
          status: AllSessionsStatus.success,
          patient: patient,
          sessions: sessions,
        ),
      );
    } on ParallelWaitError<dynamic, dynamic> catch (e) {
      emit(_failure(_firstApiCode(e.errors)));
    } on ApiException catch (e) {
      emit(_failure(e.code));
    }
  }

  AllSessionsState _failure(String code) =>
      state.copyWith(status: AllSessionsStatus.failure, errorCode: code);

  static String _firstApiCode(Object? errors) {
    if (errors case (final Object? a, final Object? b)) {
      for (final error in [a, b]) {
        if (error case AsyncError(error: final ApiException api)) {
          return api.code;
        }
      }
    }
    return ApiException.unknownCode;
  }
}
