import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/models/caregiver.dart';
import 'package:remini/features/patient_dashboard/models/patient.dart';
import 'package:remini/features/patient_dashboard/models/session_summary.dart';
import 'package:remini/features/patient_dashboard/models/trend_range.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';

part 'patient_dashboard_event.dart';
part 'patient_dashboard_state.dart';

/// State of the patient dashboard: who the patient is, their recent
/// sessions, and the period shown on the trend chart.
class PatientDashboardBloc
    extends Bloc<PatientDashboardEvent, PatientDashboardState> {
  PatientDashboardBloc(
    this._repository, {
    this.patientId = AppConfig.testPatientId,
    Stream<Object?>? sessionsChanged,
  }) : super(const PatientDashboardState()) {
    _sessionsChanged = sessionsChanged?.listen(
      (_) => add(const PatientDashboardRefreshed()),
    );
    on<PatientDashboardStarted>(_onLoad);
    on<PatientDashboardRefreshed>(_onLoad);
    on<PatientDashboardRangeChanged>(
      (event, emit) => emit(state.copyWith(range: event.range)),
    );
  }

  final PatientRepository _repository;

  /// Reloads when a new session is saved (e.g. after a run session).
  StreamSubscription<Object?>? _sessionsChanged;

  /// Sprint 1: always the seeded test patient.
  final String patientId;

  Future<void> _onLoad(
    PatientDashboardEvent event,
    Emitter<PatientDashboardState> emit,
  ) async {
    emit(state.copyWith(status: PatientDashboardStatus.loading));
    try {
      final (patient, caregiver, memoryBankSize, sessions) = await (
        _repository.getPatient(patientId),
        _repository.getCurrentCaregiver(),
        _repository.getMemoryBankSize(patientId),
        _repository.getSessions(
          patientId,
          limit: AppConfig.recentSessionsLimit,
        ),
      ).wait;
      emit(
        state.copyWith(
          status: PatientDashboardStatus.success,
          patient: patient,
          caregiver: caregiver,
          memoryBankSize: memoryBankSize,
          sessions: sessions,
        ),
      );
    } on ParallelWaitError<dynamic, dynamic> catch (e) {
      emit(_failure(_firstApiCode(e.errors)));
    } on ApiException catch (e) {
      emit(_failure(e.code));
    }
  }

  PatientDashboardState _failure(String code) =>
      state.copyWith(status: PatientDashboardStatus.failure, errorCode: code);

  static String _firstApiCode(Object? errors) {
    final list = switch (errors) {
      final (Object?, Object?, Object?, Object?) r => [r.$1, r.$2, r.$3, r.$4],
      _ => const <Object?>[],
    };
    for (final error in list) {
      if (error case AsyncError(error: final ApiException api)) return api.code;
    }
    return ApiException.unknownCode;
  }

  @override
  Future<void> close() async {
    await _sessionsChanged?.cancel();
    return super.close();
  }
}
