import 'package:equatable/equatable.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';

/// Lifecycle of the detail sheet's single request.
enum CoinDetailStatus {
  /// The Bloc exists but the fetch has not been dispatched yet.
  initial,

  /// The request is in flight — the sheet shows its own spinner, never a
  /// full-screen one (D8).
  loading,

  /// [CoinDetailState.detail] is populated and rendered.
  success,

  /// The request failed — the sheet shows the error and its retry button.
  failure,
}

/// Everything the detail sheet renders.
///
/// There is no `copyWith`: each transition replaces the state wholesale, so a
/// stale failure can never survive into a success (the bug `copyWith` invites
/// when a nullable field has to be *cleared*).
class CoinDetailState extends Equatable {
  const CoinDetailState({
    this.status = CoinDetailStatus.initial,
    this.detail,
    this.failure,
  });

  /// The sheet is loading.
  const CoinDetailState.loading() : this(status: CoinDetailStatus.loading);

  /// The sheet has data.
  const CoinDetailState.success(CoinDetail detail)
    : this(status: CoinDetailStatus.success, detail: detail);

  /// The sheet failed to load and offers a retry.
  const CoinDetailState.failure(Failure failure)
    : this(status: CoinDetailStatus.failure, failure: failure);

  /// Drives the loader / content / error switch.
  final CoinDetailStatus status;

  /// The coin, its description and its website; null until the fetch succeeds.
  final CoinDetail? detail;

  /// Why the fetch failed. Only meaningful when [status] is
  /// [CoinDetailStatus.failure].
  final Failure? failure;

  @override
  List<Object?> get props => [status, detail, failure];
}
