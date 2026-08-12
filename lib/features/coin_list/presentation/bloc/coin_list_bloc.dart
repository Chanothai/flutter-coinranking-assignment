import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin_page.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_event.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_state.dart';
import 'package:mobile_assignment/features/coin_list/presentation/composition/split_top_coins.dart';
import 'package:stream_transform/stream_transform.dart';

export 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_event.dart';
export 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_state.dart';

/// How long the user has to stop typing before a search request is sent.
///
/// Task 5 names the value; it lives here rather than at the call site so the
/// tests can name it too instead of hardcoding a second copy.
const Duration kSearchDebounce = Duration(seconds: 1);

/// Waits for a pause in the event stream, then lets only the newest event
/// through to the handler, cancelling whatever the previous one was doing.
///
/// This is task 5's "debounce 1 second before calling the API" in its entirety:
/// `.debounce` drops the keystrokes, `restartable()` abandons a request that a
/// newer query has superseded. Keeping it here — rather than a `Timer` in the
/// search field — is what makes both halves testable without pumping frames.
EventTransformer<E> debounceRestartable<E>(Duration duration) {
  return (events, mapper) =>
      restartable<E>()(events.debounce(duration), mapper);
}

/// Owns the coin list: what has been loaded, what is in flight, and what
/// failed. All pagination arithmetic lives here — the view only reports that
/// the user reached the bottom of the scroll extent.
///
/// Browse and search are two modes of this one Bloc (D3), not two Blocs: they
/// share the pagination, the error handling and — from slice 6 — the invite
/// composition, and "clear the search" has to restore the ranking, which is a
/// single-owner problem.
class CoinListBloc extends Bloc<CoinListEvent, CoinListState> {
  CoinListBloc({required this.repository}) : super(const CoinListState()) {
    // A refresh or a retry supersedes whatever is in flight.
    on<CoinListStarted>(_onStarted, transformer: restartable());
    on<CoinListRetried>(_onRetried, transformer: restartable());
    on<CoinListRefreshed>(_onRefreshed, transformer: restartable());
    // Scrolling fires continuously; every event arriving while a page is in
    // flight is dropped, so a page can never be appended twice (gotcha #8).
    on<CoinListNextPageRequested>(
      _onNextPageRequested,
      transformer: droppable(),
    );
    // Task 5: one request a second after the last keystroke, not one per
    // character.
    on<CoinListSearchQueryChanged>(
      _onSearchQueryChanged,
      transformer: debounceRestartable(kSearchDebounce),
    );
    // Clearing is immediate on purpose — see [CoinListSearchCleared].
    on<CoinListSearchCleared>(_onSearchCleared, transformer: restartable());
  }

  /// The domain contract, injected from the composition root. The Bloc never
  /// learns that a Dio client exists.
  final CoinRepository repository;

  /// The browse list as it stood when the user started searching.
  ///
  /// Clearing the search restores this instead of refetching the ranking: the
  /// coins are still valid, the user gets their list back instantly, and the
  /// rate-limited free tier (gotcha #1) is spared a request per abandoned
  /// search. Null when there is nothing worth restoring — the ranking never
  /// loaded, or it had failed — in which case clearing reloads page 1.
  CoinListState? _browseSnapshot;

  /// Offset of the page after the one currently loaded.
  ///
  /// Counts [CoinListState.topCoins] as well: in browse mode the first API page
  /// contributes three coins to the Top-3 section and seven to the main list
  /// (D1), so `coins.length` alone would re-request coins already shown.
  int get _nextOffset =>
      state.coins.length +
      (state.mode == CoinListMode.browse ? state.topCoins.length : 0);

  Future<void> _onStarted(
    CoinListStarted event,
    Emitter<CoinListState> emit,
  ) => _loadFirstPage(emit);

  Future<void> _onRetried(
    CoinListRetried event,
    Emitter<CoinListState> emit,
  ) => _loadFirstPage(emit);

  /// Pull-to-refresh (task 4): reload every coin from the first page.
  Future<void> _onRefreshed(
    CoinListRefreshed event,
    Emitter<CoinListState> emit,
  ) {
    // Refresh is a browse-mode gesture (D3): reloading the ranking on top of
    // search results would silently throw the results away. Slice 5 stops the
    // gesture being offered at all; the guard lives here too so the rule holds
    // wherever the event comes from.
    if (state.mode == CoinListMode.search) return Future<void>.value();

    return _loadFirstPage(emit, isRefresh: true);
  }

  /// The user typed, and then stopped typing for [kSearchDebounce] (task 5).
  ///
  /// By the time this runs the debounce has already collapsed the burst of
  /// keystrokes into one event, and `restartable()` has cancelled any search
  /// still in flight — so this handler only has to load a first page.
  Future<void> _onSearchQueryChanged(
    CoinListSearchQueryChanged event,
    Emitter<CoinListState> emit,
  ) async {
    // A whitespace-only query is an empty query, and an empty query is not a
    // search: [CoinListSearchCleared] has already restored browse mode without
    // waiting out the debounce. This event still travelled down the debounced
    // pipeline so that it *supersedes* a query that was queued behind it —
    // otherwise a user who types "bit" and clears half a second later would
    // watch the list flip back to search results.
    final query = event.query.trim();
    if (query.isEmpty) return;

    // Taken once, on the way in, so a second query does not overwrite the
    // ranking with the results of the first search.
    if (state.mode == CoinListMode.browse) _browseSnapshot = state;

    emit(
      state.copyWith(
        status: CoinListStatus.loading,
        mode: CoinListMode.search,
        query: query,
        // The previous list — ranking or older results — is gone, not
        // appended to. Top-3 is a browse-mode section (D3), so it is dropped
        // here; slice 6 fills it again when browse mode returns.
        coins: const [],
        topCoins: const [],
        hasReachedEnd: false,
        isLoadingMore: false,
        isRefreshing: false,
        clearFailure: true,
        clearNextPageFailure: true,
      ),
    );

    await _fetchFirstPage(emit);
  }

  /// The search field was emptied: back to the ranking, immediately.
  Future<void> _onSearchCleared(
    CoinListSearchCleared event,
    Emitter<CoinListState> emit,
  ) async {
    if (state.mode == CoinListMode.browse) return;

    final snapshot = _browseSnapshot;
    _browseSnapshot = null;

    if (snapshot != null && snapshot.status == CoinListStatus.success) {
      // Restored, not refetched: the ranking the user left is still the
      // ranking, and a request here would cost a second of staring at a
      // spinner for a list we already have.
      emit(
        snapshot.copyWith(
          isLoadingMore: false,
          isRefreshing: false,
          clearNextPageFailure: true,
        ),
      );
      return;
    }

    // Nothing to restore: the user searched before the ranking had loaded, or
    // it had failed. Load it now, as browse.
    emit(
      state.copyWith(
        status: CoinListStatus.loading,
        mode: CoinListMode.browse,
        query: '',
        coins: const [],
        topCoins: const [],
        hasReachedEnd: false,
        isLoadingMore: false,
        isRefreshing: false,
        clearFailure: true,
        clearNextPageFailure: true,
      ),
    );

    await _fetchFirstPage(emit);
  }

  /// Loads page 1 from scratch, replacing whatever the list held.
  ///
  /// Shared by [CoinListStarted], [CoinListRetried] and [CoinListRefreshed]
  /// because "replay the request that failed" and "reload everything" are both
  /// exactly the first page — of the ranking in browse mode, of the current
  /// query in search mode, which is how "Try again" replays a failed *search*
  /// rather than dropping the user back into the ranking (task 3 + task 5).
  /// [isRefresh] only changes which spinner the user sees: a refresh keeps the
  /// current list on screen under the `RefreshIndicator`, a start or a retry
  /// has nothing to keep.
  Future<void> _loadFirstPage(
    Emitter<CoinListState> emit, {
    bool isRefresh = false,
  }) async {
    emit(
      isRefresh
          ? state.copyWith(
              isRefreshing: true,
              isLoadingMore: false,
              clearNextPageFailure: true,
            )
          : state.copyWith(
              status: CoinListStatus.loading,
              isLoadingMore: false,
              clearFailure: true,
              clearNextPageFailure: true,
            ),
    );

    await _fetchFirstPage(emit);
  }

  /// Requests page 1 for whatever the state currently describes and reports
  /// the outcome. The caller has already emitted the right kind of spinner.
  Future<void> _fetchFirstPage(Emitter<CoinListState> emit) async {
    // Captured *before* awaiting, for the same reason as in
    // [_onNextPageRequested] (D3, gotcha #7): `restartable()` is registered per
    // event *type*, so it only cancels a handler that a newer event of the
    // same type superseded. Nothing cancels an in-flight search when the user
    // empties the field, because the clear is a different event — and without
    // this guard its response would land on top of the restored ranking and be
    // rendered as browse, Top-3 included. Every caller has already emitted the
    // list it is fetching for, so reading the state here is reading its own
    // request: started / refreshed capture (browse, ''), a retry captures
    // whichever mode failed, the search capture (search, query), and the
    // clear's own reload captures (browse, '').
    final mode = state.mode;
    final query = state.query;

    try {
      final page = await repository.getCoins(offset: 0, search: _search);
      if (_isStale(mode, query)) return;
      // Task 6: in the ranking, the first three coins are the Top-3 section and
      // leave the main list (D1). Search results have no ranking to take a top
      // three from, so they are never split (D3) — and the mode used is the one
      // this request was issued for, not the caller's word for it. Past the
      // guard above the two are the same, which is exactly the point.
      final split = mode == CoinListMode.browse
          ? splitTopCoins(page.coins)
          : (top: const <Coin>[], rest: page.coins);
      emit(
        state.copyWith(
          status: CoinListStatus.success,
          topCoins: split.top,
          // Assignment, replaced — never appended: a refresh is a reload of all
          // coin data, so page 1 is the whole list again.
          coins: split.rest,
          // From the raw response, never from `coins.length`: page 1 consumed
          // ten coins while contributing seven to the list (D1).
          hasReachedEnd: _isLastPage(page),
          isLoadingMore: false,
          isRefreshing: false,
          clearFailure: true,
          clearNextPageFailure: true,
        ),
      );
    } on Failure catch (failure) {
      // Same guard on the failure path: a search that failed after the user
      // cleared the field must not put an error over the restored ranking.
      if (_isStale(mode, query)) return;
      // A failed refresh reports like any other failed first page: the error
      // view with a Try again that replays it (task 3).
      emit(
        state.copyWith(
          status: CoinListStatus.failure,
          failure: failure,
          isRefreshing: false,
        ),
      );
    }
  }

  Future<void> _onNextPageRequested(
    CoinListNextPageRequested event,
    Emitter<CoinListState> emit,
  ) async {
    // Nothing to continue from: the first page is still loading or it failed.
    if (state.status != CoinListStatus.success) return;
    // The API already told us there is no page after this one.
    if (state.hasReachedEnd) return;
    // Belt and braces next to `droppable()`; also stops a retry of a failed
    // next page from stacking on top of an in-flight one.
    if (state.isLoadingMore) return;

    // Captured *before* awaiting, because the list this page belongs to can be
    // replaced while it is in flight (D3, gotcha #7): the user searches, or
    // clears, or types a new query, and a browse page 2 lands afterwards. It
    // must not be appended to somebody else's list — and unlike the first-page
    // handlers this one is `droppable()`, not `restartable()`, so nothing
    // cancels it for us.
    final mode = state.mode;
    final query = state.query;
    final offset = _nextOffset;

    emit(state.copyWith(isLoadingMore: true, clearNextPageFailure: true));

    try {
      final page = await repository.getCoins(offset: offset, search: _search);
      if (_isStale(mode, query)) return;
      emit(
        state.copyWith(
          coins: [...state.coins, ...page.coins],
          hasReachedEnd: _isLastPage(page),
          isLoadingMore: false,
          clearNextPageFailure: true,
        ),
      );
    } on Failure catch (failure) {
      // Same guard on the failure path: a browse page that failed after the
      // user moved on must not put an error under fresh search results.
      if (_isStale(mode, query)) return;
      // The list stays on screen; the failure is rendered under it so the user
      // keeps everything already loaded.
      emit(state.copyWith(isLoadingMore: false, nextPageFailure: failure));
    }
  }

  /// The `search` parameter for the list currently on screen: the query in
  /// search mode, nothing in browse mode.
  String? get _search => state.mode == CoinListMode.search ? state.query : null;

  /// Whether the list moved on while a request was in flight.
  bool _isStale(CoinListMode mode, String query) =>
      state.mode != mode || state.query != query;

  /// The end of the data is a short page, never a coin count (D1).
  ///
  /// [CoinPage.receivedCount], not `coins.length`: page 1 gives three of its
  /// ten coins to the Top-3 section, and a page that lost an unparsable entry
  /// still came back full. Either read of `coins.length` would end the list
  /// early and for good.
  bool _isLastPage(CoinPage page) => page.receivedCount < kCoinPageSize;
}
