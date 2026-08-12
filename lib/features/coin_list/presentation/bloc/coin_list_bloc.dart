import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_event.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_state.dart';

export 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_event.dart';
export 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_state.dart';

/// Owns the coin list: what has been loaded, what is in flight, and what
/// failed. All pagination arithmetic lives here — the view only reports that
/// the user reached the bottom of the scroll extent.
class CoinListBloc extends Bloc<CoinListEvent, CoinListState> {
  CoinListBloc({required this.repository}) : super(const CoinListState()) {
    // A refresh or a retry supersedes whatever is in flight.
    on<CoinListStarted>(_onStarted, transformer: restartable());
    on<CoinListRetried>(_onRetried, transformer: restartable());
    // Scrolling fires continuously; every event arriving while a page is in
    // flight is dropped, so a page can never be appended twice (gotcha #8).
    on<CoinListNextPageRequested>(
      _onNextPageRequested,
      transformer: droppable(),
    );
  }

  /// The domain contract, injected from the composition root. The Bloc never
  /// learns that a Dio client exists.
  final CoinRepository repository;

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

  /// Loads page 1 from scratch, replacing whatever the list held.
  ///
  /// Shared by [CoinListStarted] and [CoinListRetried] because "replay the
  /// request that failed" is, in browse mode, exactly the first page.
  Future<void> _loadFirstPage(Emitter<CoinListState> emit) async {
    emit(
      state.copyWith(
        status: CoinListStatus.loading,
        isLoadingMore: false,
        clearFailure: true,
        clearNextPageFailure: true,
      ),
    );

    try {
      final page = await repository.getCoins(offset: 0);
      emit(
        state.copyWith(
          status: CoinListStatus.success,
          coins: page,
          hasReachedEnd: _isLastPage(page),
          isLoadingMore: false,
          clearFailure: true,
          clearNextPageFailure: true,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(status: CoinListStatus.failure, failure: failure));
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

    emit(state.copyWith(isLoadingMore: true, clearNextPageFailure: true));

    try {
      final page = await repository.getCoins(offset: _nextOffset);
      emit(
        state.copyWith(
          coins: [...state.coins, ...page],
          hasReachedEnd: _isLastPage(page),
          isLoadingMore: false,
          clearNextPageFailure: true,
        ),
      );
    } on Failure catch (failure) {
      // The list stays on screen; the failure is rendered under it so the user
      // keeps everything already loaded.
      emit(state.copyWith(isLoadingMore: false, nextPageFailure: failure));
    }
  }

  /// The end of the data is a short page, never a coin count (D1).
  bool _isLastPage(List<Coin> page) => page.length < kCoinPageSize;
}
