import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/coin_factory.dart';

class _MockCoinRepository extends Mock implements CoinRepository {}

void main() {
  late _MockCoinRepository repository;

  /// The ten coins of page 1 and the ten of page 2, with distinct ranks so an
  /// append in the wrong order or a duplicated page is unmistakable.
  final pageOne = buildCoins(kCoinPageSize);
  final pageTwo = buildCoins(kCoinPageSize, startRank: kCoinPageSize + 1);

  /// A page the API cut short, which is the only end-of-data signal (D1).
  final shortPage = buildCoins(4, startRank: kCoinPageSize + 1);

  setUp(() {
    repository = _MockCoinRepository();
  });

  CoinListBloc buildBloc() => CoinListBloc(repository: repository);

  /// Stubs the browse endpoint. [delay] keeps a call in flight long enough for
  /// the concurrency tests to overlap with it.
  void stubCoins(List<Coin> page, {Duration delay = Duration.zero}) {
    when(
      () => repository.getCoins(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return page;
    });
  }

  void stubFailure(Failure failure) {
    when(
      () => repository.getCoins(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenThrow(failure);
  }

  /// The state a successful first page leaves behind, used to seed the
  /// pagination tests instead of replaying the load.
  final loadedFirstPage = CoinListState(
    status: CoinListStatus.success,
    coins: pageOne,
  );

  group('CoinListBloc', () {
    test('starts idle in browse mode with nothing loaded', () async {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state.status, CoinListStatus.initial);
      expect(bloc.state.mode, CoinListMode.browse);
      expect(bloc.state.query, isEmpty);
      expect(bloc.state.topCoins, isEmpty);
      expect(bloc.state.coins, isEmpty);
      expect(bloc.state.hasReachedEnd, isFalse);
      expect(bloc.state.isLoadingMore, isFalse);
      expect(bloc.state.failure, isNull);
      expect(bloc.state.nextPageFailure, isNull);
    });

    group('first page', () {
      blocTest<CoinListBloc, CoinListState>(
        'emits [loading, success] with the ten coins of the first page '
        'when started',
        setUp: () => stubCoins(pageOne),
        build: buildBloc,
        act: (bloc) => bloc.add(const CoinListStarted()),
        expect: () => [
          const CoinListState(status: CoinListStatus.loading),
          CoinListState(status: CoinListStatus.success, coins: pageOne),
        ],
      );

      blocTest<CoinListBloc, CoinListState>(
        'asks for exactly one page from the start of the ranking when started',
        setUp: () => stubCoins(pageOne),
        build: buildBloc,
        act: (bloc) => bloc.add(const CoinListStarted()),
        verify: (_) {
          verify(() => repository.getCoins(offset: 0)).called(1);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'emits [loading, failure] carrying the thrown failure when the first '
        'page fails',
        setUp: () => stubFailure(const RateLimitFailure()),
        build: buildBloc,
        act: (bloc) => bloc.add(const CoinListStarted()),
        expect: () => [
          const CoinListState(status: CoinListStatus.loading),
          const CoinListState(
            status: CoinListStatus.failure,
            failure: RateLimitFailure(),
          ),
        ],
      );

      blocTest<CoinListBloc, CoinListState>(
        'reloads the first page and clears the failure when the user retries',
        setUp: () {
          var attempt = 0;
          when(
            () => repository.getCoins(
              offset: any(named: 'offset'),
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async {
            attempt++;
            if (attempt == 1) throw const NetworkFailure();
            return pageOne;
          });
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const CoinListStarted());
          // Let the first load finish, otherwise the two restartable handlers
          // would interleave and the assertion would be about scheduling.
          await Future<void>.delayed(Duration.zero);
          bloc.add(const CoinListRetried());
        },
        expect: () => [
          const CoinListState(status: CoinListStatus.loading),
          const CoinListState(
            status: CoinListStatus.failure,
            failure: NetworkFailure(),
          ),
          const CoinListState(status: CoinListStatus.loading),
          CoinListState(status: CoinListStatus.success, coins: pageOne),
        ],
      );

      blocTest<CoinListBloc, CoinListState>(
        'reaches the end immediately when the whole ranking fits on one page',
        setUp: () => stubCoins(buildCoins(4)),
        build: buildBloc,
        act: (bloc) => bloc.add(const CoinListStarted()),
        expect: () => [
          const CoinListState(status: CoinListStatus.loading),
          CoinListState(
            status: CoinListStatus.success,
            coins: buildCoins(4),
            hasReachedEnd: true,
          ),
        ],
      );
    });

    group('pull to refresh', () {
      /// A refreshed first page carrying different coins, so "replaced" and
      /// "appended" cannot be confused with each other.
      final refreshedPage = buildCoins(kCoinPageSize, startRank: 101);

      blocTest<CoinListBloc, CoinListState>(
        'replaces every loaded coin with a fresh first page instead of '
        'appending it',
        setUp: () => stubCoins(refreshedPage),
        build: buildBloc,
        // Two pages already loaded: an append would leave 30 coins behind.
        seed: () => CoinListState(
          status: CoinListStatus.success,
          coins: [...pageOne, ...pageTwo],
        ),
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        expect: () => [
          CoinListState(
            status: CoinListStatus.success,
            coins: [...pageOne, ...pageTwo],
            isRefreshing: true,
          ),
          CoinListState(status: CoinListStatus.success, coins: refreshedPage),
        ],
        verify: (bloc) {
          expect(bloc.state.coins, hasLength(kCoinPageSize));
          expect(bloc.state.isRefreshing, isFalse);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'reloads from the start of the ranking, whatever was loaded before',
        setUp: () => stubCoins(refreshedPage),
        build: buildBloc,
        seed: () => CoinListState(
          status: CoinListStatus.success,
          coins: [...pageOne, ...pageTwo],
        ),
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        verify: (_) {
          verify(() => repository.getCoins(offset: 0)).called(1);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'reopens pagination by clearing the end-of-list flag when a full page '
        'comes back',
        setUp: () => stubCoins(refreshedPage),
        build: buildBloc,
        // The user had scrolled to the very end before pulling to refresh.
        seed: () => loadedFirstPage.copyWith(hasReachedEnd: true),
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        verify: (bloc) {
          expect(bloc.state.hasReachedEnd, isFalse);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'clears a bottom-of-list failure left by a failed next page',
        setUp: () => stubCoins(refreshedPage),
        build: buildBloc,
        seed: () =>
            loadedFirstPage.copyWith(nextPageFailure: const NetworkFailure()),
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        verify: (bloc) {
          expect(bloc.state.nextPageFailure, isNull);
          expect(bloc.state.failure, isNull);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'keeps the list on screen while refreshing instead of showing the '
        'full-screen loader',
        setUp: () =>
            stubCoins(refreshedPage, delay: const Duration(milliseconds: 30)),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        wait: const Duration(milliseconds: 10),
        verify: (bloc) {
          expect(bloc.state.status, CoinListStatus.success);
          expect(bloc.state.coins, pageOne);
          expect(bloc.state.isRefreshing, isTrue);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'reports a failed refresh as the full-screen error and stops '
        'refreshing',
        setUp: () => stubFailure(const NetworkFailure()),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        expect: () => [
          loadedFirstPage.copyWith(isRefreshing: true),
          loadedFirstPage.copyWith(
            status: CoinListStatus.failure,
            failure: const NetworkFailure(),
          ),
        ],
        verify: (bloc) {
          // The indicator must retract even when the reload failed.
          expect(bloc.state.isRefreshing, isFalse);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'ignores a refresh while the list is showing search results',
        // Slice 5 hides the gesture; the Bloc refuses it as well so the
        // ranking can never overwrite the results (D3).
        setUp: () => stubCoins(refreshedPage),
        build: buildBloc,
        seed: () => loadedFirstPage.copyWith(
          mode: CoinListMode.search,
          query: 'bit',
        ),
        act: (bloc) => bloc.add(const CoinListRefreshed()),
        expect: () => <CoinListState>[],
        verify: (_) => verifyNever(
          () => repository.getCoins(
            offset: any(named: 'offset'),
            limit: any(named: 'limit'),
          ),
        ),
      );
    });

    group('next page', () {
      blocTest<CoinListBloc, CoinListState>(
        'appends the next page under the coins already loaded, in order',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => [
          loadedFirstPage.copyWith(isLoadingMore: true),
          loadedFirstPage.copyWith(coins: [...pageOne, ...pageTwo]),
        ],
        verify: (bloc) {
          expect(
            bloc.state.coins.map((coin) => coin.rank),
            List<int>.generate(20, (index) => index + 1),
          );
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'requests the next page at an offset past every coin already loaded',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        verify: (_) {
          verify(() => repository.getCoins(offset: 10)).called(1);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'counts the top-three coins in the offset so no coin is fetched twice',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        // The shape slice 6 produces: page 1 split into a section of three and
        // a main list of seven (D1). The offset must still be 10.
        seed: () => CoinListState(
          status: CoinListStatus.success,
          topCoins: pageOne.take(3).toList(),
          coins: pageOne.skip(3).toList(),
        ),
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        verify: (_) {
          verify(() => repository.getCoins(offset: 10)).called(1);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'flags the end of the list when a page comes back shorter than ten',
        setUp: () => stubCoins(shortPage),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => [
          loadedFirstPage.copyWith(isLoadingMore: true),
          loadedFirstPage.copyWith(
            coins: [...pageOne, ...shortPage],
            hasReachedEnd: true,
          ),
        ],
      );

      blocTest<CoinListBloc, CoinListState>(
        'emits nothing and calls nobody once the end of the list is reached',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        seed: () => loadedFirstPage.copyWith(hasReachedEnd: true),
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => <CoinListState>[],
        verify: (_) => verifyNever(
          () => repository.getCoins(
            offset: any(named: 'offset'),
            limit: any(named: 'limit'),
          ),
        ),
      );

      blocTest<CoinListBloc, CoinListState>(
        'emits nothing while the first page is still loading',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        seed: () => const CoinListState(status: CoinListStatus.loading),
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => <CoinListState>[],
        verify: (_) => verifyNever(
          () => repository.getCoins(
            offset: any(named: 'offset'),
            limit: any(named: 'limit'),
          ),
        ),
      );

      blocTest<CoinListBloc, CoinListState>(
        'fetches once only when the scroll listener fires twice in a row',
        // The listener fires on nearly every frame near the bottom, so this is
        // the normal case, not an edge case (gotcha #8). `droppable()` has to
        // discard the second event while the first page is in flight.
        setUp: () =>
            stubCoins(pageTwo, delay: const Duration(milliseconds: 30)),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc
          ..add(const CoinListNextPageRequested())
          ..add(const CoinListNextPageRequested()),
        wait: const Duration(milliseconds: 100),
        expect: () => [
          loadedFirstPage.copyWith(isLoadingMore: true),
          loadedFirstPage.copyWith(coins: [...pageOne, ...pageTwo]),
        ],
        verify: (bloc) {
          verify(
            () => repository.getCoins(
              offset: any(named: 'offset'),
              limit: any(named: 'limit'),
            ),
          ).called(1);
          expect(bloc.state.coins, hasLength(2 * kCoinPageSize));
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'keeps the loaded coins and reports the failure at the bottom of the '
        'list when the next page fails',
        setUp: () => stubFailure(const NetworkFailure()),
        build: buildBloc,
        seed: () => loadedFirstPage,
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => [
          loadedFirstPage.copyWith(isLoadingMore: true),
          loadedFirstPage.copyWith(nextPageFailure: const NetworkFailure()),
        ],
        verify: (bloc) {
          expect(bloc.state.status, CoinListStatus.success);
          expect(bloc.state.coins, pageOne);
          expect(bloc.state.failure, isNull);
        },
      );

      blocTest<CoinListBloc, CoinListState>(
        'clears the bottom-of-list failure and appends when the next page is '
        'requested again',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        seed: () =>
            loadedFirstPage.copyWith(nextPageFailure: const NetworkFailure()),
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => [
          loadedFirstPage.copyWith(isLoadingMore: true),
          loadedFirstPage.copyWith(coins: [...pageOne, ...pageTwo]),
        ],
      );
    });
  });
}
