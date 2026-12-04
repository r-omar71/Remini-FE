import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:remini/core/config/app_config.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/home/data/patient_repository.dart';
import 'package:remini/features/home/domain/caregiver.dart';
import 'package:remini/features/home/domain/patient.dart';
import 'package:remini/features/home/domain/session_summary.dart';
import 'package:remini/features/home/domain/trend_range.dart';

part 'home_state.dart';

/// State of the patient dashboard: who the patient is, their recent
/// sessions, and the period shown on the trend chart.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository, {this.patientId = AppConfig.testPatientId})
    : super(const HomeState());

  final PatientRepository _repository;

  /// Sprint 1: always the seeded test patient.
  final String patientId;

  Future<void> load() async {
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

  void selectRange(TrendRange range) => emit(state.copyWith(range: range));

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
