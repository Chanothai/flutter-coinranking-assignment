import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_event.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_state.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';

export 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_event.dart';
export 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_state.dart';

/// Owns one coin's detail payload for as long as its sheet is open.
///
/// Scoped to the sheet's route rather than to the app: it holds no list state
/// and the list holds no detail state, so opening and closing the sheet cannot
/// disturb the list's scroll position or its pagination (ARCHITECTURE.md §3).
class CoinDetailBloc extends Bloc<CoinDetailEvent, CoinDetailState> {
  CoinDetailBloc({required this.repository, required this.uuid})
    : super(const CoinDetailState()) {
    // One handler over the whole sealed event type, deliberately: both events
    // mean "load this coin", and `restartable()` only cancels handlers
    // registered under the *same* type. Registered per event — the obvious
    // shape — a retry tapped while a slow first request was in flight would
    // not supersede it, and the older answer could still land last.
    on<CoinDetailEvent>(
      (event, emit) => _load(emit),
      transformer: restartable(),
    );
  }

  /// The domain contract, injected from the sheet's composition point.
  final CoinRepository repository;

  /// Which coin this sheet describes.
  final String uuid;

  Future<void> _load(Emitter<CoinDetailState> emit) async {
    emit(const CoinDetailState.loading());

    try {
      emit(CoinDetailState.success(await repository.getCoinDetail(uuid)));
    } on Failure catch (failure) {
      emit(CoinDetailState.failure(failure));
    }
  }
}
