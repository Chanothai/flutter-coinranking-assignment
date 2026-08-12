import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_bloc.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/coin_factory.dart';

class _MockCoinRepository extends Mock implements CoinRepository {}

void main() {
  late _MockCoinRepository repository;

  const uuid = 'Qwsogvtv82FCd';
  final detail = buildCoinDetail();

  setUp(() {
    repository = _MockCoinRepository();
  });

  CoinDetailBloc buildBloc() =>
      CoinDetailBloc(repository: repository, uuid: uuid);

  void stubDetail(CoinDetail value) {
    when(() => repository.getCoinDetail(any())).thenAnswer((_) async => value);
  }

  group('CoinDetailBloc', () {
    test('starts idle with nothing to render', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state.status, CoinDetailStatus.initial);
      expect(bloc.state.detail, isNull);
      expect(bloc.state.failure, isNull);
    });

    blocTest<CoinDetailBloc, CoinDetailState>(
      'emits [loading, success] with the coin detail when the sheet opens',
      setUp: () => stubDetail(detail),
      build: buildBloc,
      act: (bloc) => bloc.add(const CoinDetailRequested()),
      expect: () => [
        const CoinDetailState.loading(),
        CoinDetailState.success(detail),
      ],
    );

    blocTest<CoinDetailBloc, CoinDetailState>(
      'asks the repository for the coin the sheet was opened with',
      setUp: () => stubDetail(detail),
      build: buildBloc,
      act: (bloc) => bloc.add(const CoinDetailRequested()),
      verify: (_) {
        verify(() => repository.getCoinDetail(uuid)).called(1);
      },
    );

    blocTest<CoinDetailBloc, CoinDetailState>(
      'emits [loading, failure] carrying the thrown failure when the request '
      'fails',
      setUp: () {
        when(
          () => repository.getCoinDetail(any()),
        ).thenThrow(const RateLimitFailure());
      },
      build: buildBloc,
      act: (bloc) => bloc.add(const CoinDetailRequested()),
      expect: () => [
        const CoinDetailState.loading(),
        const CoinDetailState.failure(RateLimitFailure()),
      ],
      verify: (bloc) {
        // The sheet must not render half a coin next to an error.
        expect(bloc.state.detail, isNull);
      },
    );

    blocTest<CoinDetailBloc, CoinDetailState>(
      'reloads the detail and drops the failure when the user retries',
      setUp: () {
        var attempt = 0;
        when(() => repository.getCoinDetail(any())).thenAnswer((_) async {
          attempt++;
          if (attempt == 1) throw const NetworkFailure();
          return detail;
        });
      },
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const CoinDetailRequested());
        // Let the first request settle: two restartable handlers started in the
        // same microtask would make this a test about scheduling.
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CoinDetailRetried());
      },
      expect: () => [
        const CoinDetailState.loading(),
        const CoinDetailState.failure(NetworkFailure()),
        const CoinDetailState.loading(),
        CoinDetailState.success(detail),
      ],
      verify: (bloc) {
        expect(bloc.state.failure, isNull);
        verify(() => repository.getCoinDetail(uuid)).called(2);
      },
    );

    blocTest<CoinDetailBloc, CoinDetailState>(
      'keeps only the newest answer when a retry restarts a request that is '
      'still in flight',
      setUp: () {
        var attempts = 0;
        when(() => repository.getCoinDetail(any())).thenAnswer((_) async {
          // Read *before* awaiting: a counter read afterwards would be at its
          // final value in both answers, and the assertion below would hold
          // however the two requests interleaved.
          final attempt = ++attempts;
          // The first request is the slow one, so without `restartable()` it
          // would land last and overwrite the fresher answer.
          await Future<void>.delayed(
            Duration(milliseconds: attempt == 1 ? 60 : 5),
          );
          return buildCoinDetail(description: 'attempt $attempt');
        });
      },
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const CoinDetailRequested())
        ..add(const CoinDetailRetried()),
      wait: const Duration(milliseconds: 150),
      verify: (bloc) {
        expect(bloc.state.detail?.description, 'attempt 2');
      },
    );
  });
}
