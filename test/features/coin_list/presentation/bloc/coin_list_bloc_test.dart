import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mobile_assignment/features/coin_list/presentation/composition/split_top_coins.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/coin_factory.dart';

class _MockCoinRepository extends Mock implements CoinRepository {}

/// A [CoinListBloc] that can start from an arbitrary state.
///
/// Exactly what `blocTest`'s `seed:` does, made available to the fake-clock
/// tests below, which cannot use `blocTest` at all. The seed is applied before
/// anything listens, so it never appears in the recorded state sequence.
class _SeededCoinListBloc extends CoinListBloc {
  _SeededCoinListBloc({required super.repository, CoinListState? seed}) {
    if (seed != null) emit(seed);
  }
}

void main() {
  late _MockCoinRepository repository;

  /// The ten coins of page 1 and the ten of page 2, with distinct ranks so an
  /// append in the wrong order or a duplicated page is unmistakable.
  final pageOne = buildCoins(kCoinPageSize);
  final pageTwo = buildCoins(kCoinPageSize, startRank: kCoinPageSize + 1);

  /// A page the API cut short, which is the only end-of-data signal (D1).
  final shortPage = buildCoins(4, startRank: kCoinPageSize + 1);

  /// Page 1 as the Bloc stores it once the Top-3 split has been applied (D1):
  /// ranks 1–3 in the section, the other seven starting the main list.
  final topThree = pageOne.take(kTopCoinCount).toList();
  final mainListPageOne = pageOne.skip(kTopCoinCount).toList();

  setUp(() {
    repository = _MockCoinRepository();
  });

  CoinListBloc buildBloc() => CoinListBloc(repository: repository);

  /// Stubs the browse endpoint. [delay] keeps a call in flight long enough for
  /// the concurrency tests to overlap with it. [receivedCount] describes a page
  /// the API sent in full but the parser could not read whole.
  void stubCoins(
    List<Coin> page, {
    Duration delay = Duration.zero,
    int? receivedCount,
  }) {
    when(
      () => repository.getCoins(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return buildPage(page, receivedCount: receivedCount);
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

  /// Stubs the `?search=` endpoint for one exact [query].
  ///
  /// Bound to the query rather than to `any()` so that a request carrying the
  /// wrong term — an untrimmed one, or one the debounce should have discarded —
  /// fails the test loudly instead of quietly returning these coins.
  void stubSearch(
    String query,
    List<Coin> page, {
    Duration delay = Duration.zero,
  }) {
    when(
      () => repository.getCoins(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
        search: query,
      ),
    ).thenAnswer((_) async {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return buildPage(page);
    });
  }

  void stubSearchFailure(String query, Failure failure) {
    when(
      () => repository.getCoins(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
        search: query,
      ),
    ).thenThrow(failure);
  }

  /// Every call to the browse endpoint (`search` absent), whatever the offset.
  void verifyNoBrowseRequest() => verifyNever(
    () => repository.getCoins(
      offset: any(named: 'offset'),
      limit: any(named: 'limit'),
    ),
  );

  /// Every call to the `?search=` endpoint, whatever the query or offset.
  ///
  /// `isNotNull` is what makes it a *search* assertion: a bare `any()` would
  /// match the browse calls too, since those carry `search: null`.
  void verifyNoSearchRequest() => verifyNever(
    () => repository.getCoins(
      offset: any(named: 'offset'),
      limit: any(named: 'limit'),
      search: any(named: 'search', that: isNotNull),
    ),
  );

  /// The state a successful first page leaves behind, used to seed the
  /// pagination tests instead of replaying the load.
  final loadedFirstPage = CoinListState(
    status: CoinListStatus.success,
    coins: pageOne,
  );

  /// The state a successful *browse* first page leaves behind: the Top-3
  /// section filled and the main list holding the seven coins below it (D1).
  final loadedRanking = CoinListState(
    status: CoinListStatus.success,
    topCoins: topThree,
    coins: mainListPageOne,
  );

  /// Runs [body] against a Bloc whose clock the test controls.
  ///
  /// The 1-second debounce is crossed by *advancing* time, never by sleeping
  /// through it (`test-quality` rule 3): each of these tests completes in
  /// microseconds and cannot flake on a loaded machine. `blocTest` cannot be
  /// used for them because its `wait:` is a real `Future.delayed`.
  void searchTest(
    String description,
    void Function(
      CoinListBloc bloc,
      List<CoinListState> states,
      FakeAsync clock,
    )
    body, {
    CoinListState? seed,
  }) {
    test(description, () {
      fakeAsync((clock) {
        final bloc = _SeededCoinListBloc(repository: repository, seed: seed);
        final states = <CoinListState>[];
        final subscription = bloc.stream.listen(states.add);
        try {
          body(bloc, states, clock);
        } finally {
          unawaited(subscription.cancel());
          unawaited(bloc.close());
          clock.flushMicrotasks();
        }
      });
    });
  }

  /// One keystroke. Nothing reaches the repository until the clock moves.
  void type(CoinListBloc bloc, String query) =>
      bloc.add(CoinListSearchQueryChanged(query));

  /// The user stopped typing for long enough that the debounce fires.
  void pauseTyping(FakeAsync clock) =>
      clock.elapse(kSearchDebounce + const Duration(milliseconds: 1));

  /// Types [query] and waits out the debounce, leaving the results loaded.
  void searchFor(CoinListBloc bloc, FakeAsync clock, String query) {
    type(bloc, query);
    pauseTyping(clock);
  }

  /// Empties the field, exactly as the view does (see `CoinSearchField`): the
  /// empty query goes down the debounced pipeline so it supersedes anything
  /// queued there, and the undebounced clear restores browse mode at once.
  void clearSearch(CoinListBloc bloc) => bloc
    ..add(const CoinListSearchQueryChanged(''))
    ..add(const CoinListSearchCleared());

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
        'emits [loading, success] with the ten coins of the first page, split '
        'into the Top-3 section and the main list, when started',
        setUp: () => stubCoins(pageOne),
        build: buildBloc,
        act: (bloc) => bloc.add(const CoinListStarted()),
        expect: () => [
          const CoinListState(status: CoinListStatus.loading),
          loadedRanking,
        ],
        verify: (bloc) {
          // D1 in one assertion: ten coins arrived, three went to the section,
          // seven to the list, and none of them is in both.
          expect(bloc.state.topCoins, hasLength(3));
          expect(bloc.state.coins, hasLength(7));
          expect(
            [...bloc.state.topCoins, ...bloc.state.coins],
            pageOne,
          );
        },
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
            return buildPage(pageOne);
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
          loadedRanking,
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
            // Split all the same: three cards and a one-coin list (D1).
            topCoins: buildCoins(4).take(3).toList(),
            coins: buildCoins(4).skip(3).toList(),
            // Read from the four coins the API returned, never from the one
            // coin left in the main list.
            hasReachedEnd: true,
          ),
        ],
      );

      blocTest<CoinListBloc, CoinListState>(
        'keeps paginating when a full page arrives with an entry the parser '
        'had to drop',
        // The page was ten long; nine coins came out of it. Judging the end of
        // the data on the nine would stop the ranking dead — silently, with no
        // error and no spinner — for one piece of junk in one page, so the
        // API's count is what decides (D1).
        setUp: () => stubCoins(buildCoins(9), receivedCount: kCoinPageSize),
        build: buildBloc,
        act: (bloc) => bloc.add(const CoinListStarted()),
        verify: (bloc) {
          expect(bloc.state.hasReachedEnd, isFalse);
          expect(bloc.state.topCoins, hasLength(kTopCoinCount));
          expect(bloc.state.coins, hasLength(6));
        },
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
          CoinListState(
            status: CoinListStatus.success,
            topCoins: refreshedPage.take(3).toList(),
            coins: refreshedPage.skip(3).toList(),
          ),
        ],
        verify: (bloc) {
          // Seven in the list and three in the section: the refreshed page is
          // split exactly as a cold start is (D1), not appended to the twenty
          // coins that were on screen.
          expect(bloc.state.coins, hasLength(kCoinPageSize - 3));
          expect(bloc.state.topCoins, hasLength(3));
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

    group('Top-3 section', () {
      blocTest<CoinListBloc, CoinListState>(
        'appends the next page to the main list and leaves the section '
        'untouched',
        setUp: () => stubCoins(pageTwo),
        build: buildBloc,
        seed: () => loadedRanking,
        act: (bloc) => bloc.add(const CoinListNextPageRequested()),
        expect: () => [
          loadedRanking.copyWith(isLoadingMore: true),
          loadedRanking.copyWith(coins: [...mainListPageOne, ...pageTwo]),
        ],
        verify: (bloc) {
          // Only the first page is ever split (D1): page 2 arrives whole, so
          // the list grows to seventeen while the section stays at three.
          expect(bloc.state.coins, hasLength(17));
          expect(bloc.state.topCoins, topThree);
          expect(
            bloc.state.coins.map((coin) => coin.rank),
            List<int>.generate(17, (index) => index + 4),
            reason: 'the main list starts at rank 4 and stays in order',
          );
        },
      );

      searchTest(
        'never splits a page of search results into a section',
        (bloc, states, clock) {
          final results = buildCoins(kCoinPageSize, startRank: 501);
          stubSearch('bit', results);

          searchFor(bloc, clock, 'bit');

          // All ten results are rows; there is no ranking to take a top three
          // from, and task 6 puts the section on the ranking only (D3).
          expect(bloc.state.topCoins, isEmpty);
          expect(bloc.state.coins, results);
        },
      );

      searchTest(
        'hides the section while searching and restores it when the search is '
        'cleared',
        (bloc, states, clock) {
          stubCoins(pageOne);
          stubSearch('bit', buildCoins(kCoinPageSize, startRank: 501));

          bloc.add(const CoinListStarted());
          clock.flushMicrotasks();
          expect(bloc.state.topCoins, topThree);

          searchFor(bloc, clock, 'bit');
          expect(bloc.state.topCoins, isEmpty);
          expect(bloc.state.mode, CoinListMode.search);

          clearSearch(bloc);
          clock.flushMicrotasks();

          expect(bloc.state.mode, CoinListMode.browse);
          expect(bloc.state.topCoins, topThree);
          expect(bloc.state.coins, mainListPageOne);
        },
      );
    });

    group('search', () {
      /// Results carry ranks far from the ranking's, so a state holding browse
      /// coins can never be mistaken for one holding results.
      final results = buildCoins(kCoinPageSize, startRank: 501);
      final resultsPageTwo = buildCoins(kCoinPageSize, startRank: 511);

      /// A search state as the Bloc leaves it once results are on screen.
      final loadedResults = CoinListState(
        status: CoinListStatus.success,
        mode: CoinListMode.search,
        query: 'bit',
        coins: results,
      );

      group('debounce', () {
        searchTest(
          'sends one request only, for the last query, when three keystrokes '
          'land inside the debounce window',
          (bloc, states, clock) {
            stubSearch('bit', results);

            // "b", "bi", "bit" — the burst a real user produces.
            type(bloc, 'b');
            clock.elapse(const Duration(milliseconds: 120));
            type(bloc, 'bi');
            clock.elapse(const Duration(milliseconds: 120));
            type(bloc, 'bit');

            clock.elapse(const Duration(milliseconds: 900));
            verifyNoSearchRequest();

            clock.elapse(const Duration(milliseconds: 200));
            verify(
              () => repository.getCoins(offset: 0, search: 'bit'),
            ).called(1);
            // Neither prefix was ever requested.
            verifyNever(() => repository.getCoins(offset: 0, search: 'b'));
            verifyNever(() => repository.getCoins(offset: 0, search: 'bi'));
            expect(bloc.state.coins, results);
          },
        );

        searchTest(
          'restarts the one-second window on every keystroke instead of firing '
          'at a fixed rate',
          (bloc, states, clock) {
            stubSearch('bi', results);

            type(bloc, 'b');
            clock.elapse(const Duration(milliseconds: 800));
            type(bloc, 'bi');
            // 1.6s since the first keystroke, but only 0.8s since the last.
            clock.elapse(const Duration(milliseconds: 800));
            verifyNoSearchRequest();

            clock.elapse(const Duration(milliseconds: 300));
            verify(
              () => repository.getCoins(offset: 0, search: 'bi'),
            ).called(1);
          },
        );

        searchTest('trims the query before it reaches the API', (
          bloc,
          states,
          clock,
        ) {
          stubSearch('bit', results);

          searchFor(bloc, clock, '  bit  ');

          verify(() => repository.getCoins(offset: 0, search: 'bit')).called(1);
          expect(bloc.state.query, 'bit');
        });

        searchTest(
          'ignores a whitespace-only query and stays on the ranking',
          (bloc, states, clock) {
            stubCoins(pageOne);
            bloc.add(const CoinListStarted());
            clock.flushMicrotasks();
            states.clear();

            searchFor(bloc, clock, '   ');

            expect(states, isEmpty);
            expect(bloc.state.mode, CoinListMode.browse);
            expect(bloc.state.coins, mainListPageOne);
            expect(bloc.state.topCoins, topThree);
            verifyNoSearchRequest();
          },
        );
      });

      group('results', () {
        searchTest(
          'replaces the list with the results of the query, in search mode',
          (bloc, states, clock) {
            stubSearch('bit', results);

            searchFor(bloc, clock, 'bit');

            expect(states, [
              // The ranking is gone the moment the search starts: no stale
              // coins under a search field, and no Top-3 section (D3).
              const CoinListState(
                status: CoinListStatus.loading,
                mode: CoinListMode.search,
                query: 'bit',
              ),
              loadedResults,
            ]);
          },
        );

        searchTest(
          'drops the Top-3 section when the ranking gives way to results',
          // The shape slice 6 produces: page 1 split into a section of three
          // and a main list of seven (D1). Searching must clear both.
          (bloc, states, clock) {
            stubSearch('bit', results);

            searchFor(bloc, clock, 'bit');

            expect(bloc.state.topCoins, isEmpty);
            expect(bloc.state.coins, results);
          },
          seed: CoinListState(
            status: CoinListStatus.success,
            topCoins: pageOne.take(3).toList(),
            coins: pageOne.skip(3).toList(),
          ),
        );

        searchTest(
          'shows the empty state, not a failure, when the query matches no '
          'coin',
          (bloc, states, clock) {
            stubSearch('zzzz', const []);

            searchFor(bloc, clock, 'zzzz');

            expect(bloc.state.status, CoinListStatus.success);
            expect(bloc.state.failure, isNull);
            expect(bloc.state.coins, isEmpty);
            expect(bloc.state.hasNoSearchResults, isTrue);
          },
        );

        searchTest(
          'abandons a search still in flight when the user types a new query',
          (bloc, states, clock) {
            stubSearch('bit', pageOne, delay: const Duration(seconds: 3));
            stubSearch('doge', results);

            searchFor(bloc, clock, 'bit');
            searchFor(bloc, clock, 'doge');
            // Long enough for the abandoned "bit" request to answer.
            clock.elapse(const Duration(seconds: 5));

            expect(bloc.state.query, 'doge');
            expect(bloc.state.coins, results);
            expect(
              states.any((state) => state.coins.contains(pageOne.first)),
              isFalse,
              reason: 'a superseded search must never reach the screen',
            );
          },
        );

        searchTest(
          'replays the search, not the ranking, when Try again follows a '
          'failed search',
          (bloc, states, clock) {
            stubSearchFailure('bit', const RateLimitFailure());

            searchFor(bloc, clock, 'bit');
            expect(bloc.state.status, CoinListStatus.failure);
            expect(bloc.state.failure, const RateLimitFailure());

            stubSearch('bit', results);
            bloc.add(const CoinListRetried());
            clock.flushMicrotasks();

            expect(bloc.state.mode, CoinListMode.search);
            expect(bloc.state.coins, results);
            verify(
              () => repository.getCoins(offset: 0, search: 'bit'),
            ).called(2);
            // The retry must not quietly drop the user back into the ranking.
            verifyNoBrowseRequest();
          },
        );

        searchTest('ignores a refresh while results are on screen', (
          bloc,
          states,
          clock,
        ) {
          stubSearch('bit', results);
          searchFor(bloc, clock, 'bit');
          states.clear();

          bloc.add(const CoinListRefreshed());
          clock.elapse(const Duration(seconds: 2));

          expect(states, isEmpty);
          expect(bloc.state.coins, results);
          verifyNoBrowseRequest();
        });
      });

      group('pagination inside results', () {
        searchTest(
          'asks for the next page of the same query and appends it',
          (bloc, states, clock) {
            when(
              () => repository.getCoins(
                offset: any(named: 'offset'),
                limit: any(named: 'limit'),
                search: 'bit',
              ),
            ).thenAnswer((invocation) async {
              final offset = invocation.namedArguments[#offset] as int;
              return buildPage(offset == 0 ? results : resultsPageTwo);
            });

            searchFor(bloc, clock, 'bit');
            bloc.add(const CoinListNextPageRequested());
            clock.flushMicrotasks();

            verify(
              () => repository.getCoins(offset: kCoinPageSize, search: 'bit'),
            ).called(1);
            expect(bloc.state.coins, [...results, ...resultsPageTwo]);
            expect(bloc.state.isLoadingMore, isFalse);
          },
        );

        searchTest(
          'discards a browse page that lands after a search has taken over',
          // The race from gotcha #7: page 2 of the ranking is still in flight
          // when the user searches. Appending it would splice ranking coins
          // into the results.
          (bloc, states, clock) {
            when(
              () => repository.getCoins(
                offset: any(named: 'offset'),
                limit: any(named: 'limit'),
              ),
            ).thenAnswer((invocation) async {
              final offset = invocation.namedArguments[#offset] as int;
              if (offset == 0) return buildPage(pageOne);
              await Future<void>.delayed(const Duration(seconds: 3));
              return buildPage(pageTwo);
            });
            stubSearch('bit', results);

            bloc.add(const CoinListStarted());
            clock.flushMicrotasks();

            bloc.add(const CoinListNextPageRequested());
            clock.elapse(const Duration(milliseconds: 100));
            expect(
              bloc.state.isLoadingMore,
              isTrue,
              reason: 'the browse page must genuinely be in flight',
            );

            searchFor(bloc, clock, 'bit');
            expect(bloc.state.coins, results);

            // The abandoned browse page finally answers.
            clock.elapse(const Duration(seconds: 5));

            verify(
              () => repository.getCoins(offset: kCoinPageSize),
            ).called(1);
            expect(bloc.state.mode, CoinListMode.search);
            expect(bloc.state.coins, results);
            expect(
              states.any((state) => state.coins.contains(pageTwo.first)),
              isFalse,
              reason: 'a browse page must not append onto search results',
            );
          },
        );
      });

      group('clearing', () {
        searchTest(
          'restores the ranking immediately, and without a request, when the '
          'search is cleared',
          (bloc, states, clock) {
            stubCoins(pageOne);
            stubSearch('bit', results);
            bloc.add(const CoinListStarted());
            clock.flushMicrotasks();
            searchFor(bloc, clock, 'bit');
            states.clear();

            clearSearch(bloc);
            // Microtasks only: not one millisecond of the debounce is spent.
            clock.flushMicrotasks();

            expect(states, [loadedRanking]);
            expect(bloc.state.mode, CoinListMode.browse);
            expect(bloc.state.query, isEmpty);
            // Task 6: the section comes back with the ranking it belongs to.
            expect(bloc.state.topCoins, topThree);
            // Only the original load: the ranking was restored, not refetched.
            verify(() => repository.getCoins(offset: 0)).called(1);
          },
        );

        searchTest(
          'stays on the ranking when a query still inside its debounce window '
          'is cancelled by a clear',
          (bloc, states, clock) {
            stubCoins(pageOne);
            stubSearch('bit', results);
            bloc.add(const CoinListStarted());
            clock.flushMicrotasks();
            states.clear();

            type(bloc, 'bit');
            clock.elapse(const Duration(milliseconds: 300));
            clearSearch(bloc);
            clock.elapse(const Duration(seconds: 3));

            expect(states, isEmpty);
            expect(bloc.state.mode, CoinListMode.browse);
            expect(bloc.state.coins, mainListPageOne);
            expect(bloc.state.topCoins, topThree);
            verifyNoSearchRequest();
          },
        );

        searchTest(
          'stays on the ranking when the search request is already in flight '
          'as the clear arrives',
          // The companion of the row above, and the one that actually bites:
          // there the query never left the debounce window, here the request
          // is out and the user taps the X while its spinner is showing.
          // `restartable()` cannot help — it is registered per event *type*, so
          // `CoinListSearchCleared` does not cancel the search handler — and
          // without the staleness guard in `_fetchFirstPage` the late response
          // repaints the restored ranking with search results, in browse mode,
          // Top-3 included.
          //
          // The response has to land within a second of the clear for this to
          // be about the guard at all: the empty query the field also sends
          // travels down the debounced pipeline, and when *it* arrives a second
          // later `restartable()` does cancel the search handler. That second
          // is the whole window the user can hit, and it is where a real
          // request answers.
          (bloc, states, clock) {
            stubCoins(pageOne);
            stubSearch(
              'bit',
              results,
              delay: const Duration(milliseconds: 500),
            );
            bloc.add(const CoinListStarted());
            clock.flushMicrotasks();

            searchFor(bloc, clock, 'bit');
            clock.elapse(const Duration(milliseconds: 200));
            expect(
              bloc.state.status,
              CoinListStatus.loading,
              reason: 'the search request must genuinely be in flight',
            );
            states.clear();

            clearSearch(bloc);
            clock.flushMicrotasks();
            expect(bloc.state, loadedRanking);

            // The abandoned search answers 300 ms after the clear.
            clock.elapse(const Duration(seconds: 5));

            expect(states, [loadedRanking]);
            expect(bloc.state, loadedRanking);
            expect(bloc.state.mode, CoinListMode.browse);
            expect(bloc.state.topCoins, topThree);
            expect(
              states.any((state) => state.coins.contains(results.first)),
              isFalse,
              reason: 'an abandoned search must not repaint the ranking',
            );
          },
        );

        searchTest(
          'keeps the restored ranking when the abandoned search fails after '
          'the clear',
          // Same race, failure path: the error view would otherwise cover a
          // ranking that is on screen and perfectly fine.
          (bloc, states, clock) {
            stubCoins(pageOne);
            when(
              () => repository.getCoins(
                offset: any(named: 'offset'),
                limit: any(named: 'limit'),
                search: 'bit',
              ),
            ).thenAnswer((_) async {
              await Future<void>.delayed(const Duration(milliseconds: 500));
              throw const NetworkFailure();
            });
            bloc.add(const CoinListStarted());
            clock.flushMicrotasks();

            searchFor(bloc, clock, 'bit');
            clock.elapse(const Duration(milliseconds: 200));
            states.clear();

            clearSearch(bloc);
            clock
              ..flushMicrotasks()
              // The abandoned search fails 300 ms after the clear.
              ..elapse(const Duration(seconds: 5));

            expect(states, [loadedRanking]);
            expect(bloc.state.status, CoinListStatus.success);
            expect(bloc.state.failure, isNull);
          },
        );

        searchTest(
          'loads the ranking when the search is cleared before the ranking '
          'ever loaded',
          (bloc, states, clock) {
            stubSearch('bit', results);
            searchFor(bloc, clock, 'bit');
            stubCoins(pageOne);
            states.clear();

            clearSearch(bloc);
            clock.flushMicrotasks();

            expect(states, [
              const CoinListState(status: CoinListStatus.loading),
              loadedRanking,
            ]);
            verify(() => repository.getCoins(offset: 0)).called(1);
          },
        );

        searchTest('does nothing when the list is already browsing', (
          bloc,
          states,
          clock,
        ) {
          stubCoins(pageOne);
          bloc.add(const CoinListStarted());
          clock.flushMicrotasks();
          states.clear();

          clearSearch(bloc);
          clock.elapse(const Duration(seconds: 3));

          expect(states, isEmpty);
        });
      });
    });
  });
}
