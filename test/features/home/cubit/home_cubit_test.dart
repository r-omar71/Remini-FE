import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/home/cubit/home_cubit.dart';
import 'package:remini/features/home/domain/trend_range.dart';

import '../../../helpers/pump_app.dart';

void main() {
  group('HomeCubit', () {
    blocTest<HomeCubit, HomeState>(
      'loads the patient, caregiver, memory bank and sessions',
      build: () => HomeCubit(testPatientRepository()),
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
        isA<HomeState>()
            .having((s) => s.status, 'status', HomeStatus.success)
            .having((s) => s.patient?.name, 'name', 'Fatimah Ahmed')
            .having((s) => s.caregiver?.initials, 'initials', 'NA')
            .having((s) => s.memoryBankSize, 'memoryBankSize', 12)
            .having((s) => s.recentSessions.length, 'recent', 3),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'fails with the backend error code for an unknown patient',
      build: () => HomeCubit(testPatientRepository(), patientId: 'nobody'),
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
        isA<HomeState>()
            .having((s) => s.status, 'status', HomeStatus.failure)
            .having(
              (s) => s.errorCode,
              'errorCode',
              ApiException.patientNotFoundCode,
            ),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'shows fewer sessions on the chart for a shorter period',
      build: () => HomeCubit(testPatientRepository()),
      act: (cubit) async {
        await cubit.load();
        cubit.selectRange(TrendRange.week);
      },
      skip: 2,
      verify: (cubit) {
        final now = DateTime.now();
        expect(cubit.state.range, TrendRange.week);
        expect(cubit.state.trendSessions(now), hasLength(1));
      },
    );
  });
}
