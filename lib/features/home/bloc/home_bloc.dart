import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/home/models/caregiver.dart';
import 'package:remini/features/home/models/patient.dart';
import 'package:remini/features/home/models/session_summary.dart';
import 'package:remini/features/home/models/trend_range.dart';
import 'package:remini/features/home/repository/patient_repository.dart';

part 'home_event.dart';
part 'home_state.dart';

/// State of the patient dashboard: who the patient is, their recent
/// sessions, and the period shown on the trend chart.
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc(this._repository, {this.patientId = AppConfig.testPatientId})
    : super(const HomeState()) {
    on<HomeStarted>(_onLoad);
    on<HomeRefreshed>(_onLoad);
    on<HomeRangeChanged>(
      (event, emit) => emit(state.copyWith(range: event.range)),
    );
  }

  final PatientRepository _repository;

  /// Sprint 1: always the seeded test patient.
  final String patientId;

  Future<void> _onLoad(HomeEvent event, Emitter<HomeState> emit) async {
    emit(state.copyWith(status: HomeStatus.loading));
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
          status: HomeStatus.success,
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

  HomeState _failure(String code) =>
      state.copyWith(status: HomeStatus.failure, errorCode: code);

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
}
