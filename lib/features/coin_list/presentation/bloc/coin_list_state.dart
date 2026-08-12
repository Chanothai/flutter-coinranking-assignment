import 'package:equatable/equatable.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// Lifecycle of the coin list as a whole (the full-screen states).
///
/// Next-page loading is *not* a status: it happens while the list is already
/// [success] and must not replace the list with a spinner.
enum CoinListStatus {
  /// Nothing requested yet; the Bloc has just been created.
  initial,

  /// The first page is in flight — the screen shows the full-screen loader.
  loading,

  /// A page has arrived; the list is rendered.
  success,

  /// The first page failed — the screen shows the error-and-retry view.
  failure,
}

/// Whether the list is showing the ranking or the result of a search (D3).
///
/// Search lands in slice 5; the field exists from the start so pagination,
/// composition and refresh rules read the same value in both modes.
enum CoinListMode {
  /// The Coinranking ranking, paginated from offset 0.
  browse,

  /// Results for [CoinListState.query], paginated within the results.
  search,
}

/// Everything the coin list screen renders, as one value object.
class CoinListState extends Equatable {
  const CoinListState({
    this.status = CoinListStatus.initial,
    this.mode = CoinListMode.browse,
    this.query = '',
    this.topCoins = const [],
    this.coins = const [],
    this.hasReachedEnd = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.failure,
    this.nextPageFailure,
  });

  /// Drives the full-screen loader / list / error switch.
  final CoinListStatus status;

  /// Browse or search (D3).
  final CoinListMode mode;

  /// The active search term; always empty while [mode] is
  /// [CoinListMode.browse].
  final String query;

  /// Ranks 1–3, lifted out of the main list in browse mode (D1).
  ///
  /// Stays empty until slice 6 implements the Top-3 section, but pagination
  /// already counts it so that adding the split cannot break the offset math.
  final List<Coin> topCoins;

  /// The coins rendered in the main list, in API order.
  final List<Coin> coins;

  /// True once a page came back shorter than the requested page size, which is
  /// the only reliable end-of-data signal (D1: `coins.length` cannot be used
  /// because page 1 diverts three coins into [topCoins]).
  final bool hasReachedEnd;

  /// A next page is in flight — renders the bottom-of-list loader.
  final bool isLoadingMore;

  /// A pull-to-refresh is in flight (task 4).
  ///
  /// Distinct from [CoinListStatus.loading] on purpose: the list stays on
  /// screen under the `RefreshIndicator`'s own spinner instead of being
  /// replaced by the full-screen loader. The view also waits for this flag to
  /// go false before it lets the indicator retract.
  final bool isRefreshing;

  /// Why the first page failed. Only meaningful when [status] is
  /// [CoinListStatus.failure].
  final Failure? failure;

  /// Why the most recent next-page request failed. Rendered at the bottom of
  /// the list so an already-loaded list is never thrown away.
  final Failure? nextPageFailure;

  /// True once a search has come back with nothing at all.
  ///
  /// Task 5 asks for a dedicated empty state, so this is deliberately *not*
  /// expressed as a failure (D3): the request succeeded, the query simply
  /// matches no coin.
  bool get hasNoSearchResults =>
      mode == CoinListMode.search &&
      status == CoinListStatus.success &&
      coins.isEmpty;

  /// Copies the state, with explicit flags for *clearing* the two nullable
  /// failures — `copyWith(failure: null)` cannot express "remove it".
  CoinListState copyWith({
    CoinListStatus? status,
    CoinListMode? mode,
    String? query,
    List<Coin>? topCoins,
    List<Coin>? coins,
    bool? hasReachedEnd,
    bool? isLoadingMore,
    bool? isRefreshing,
    Failure? failure,
    bool clearFailure = false,
    Failure? nextPageFailure,
    bool clearNextPageFailure = false,
  }) {
    return CoinListState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      query: query ?? this.query,
      topCoins: topCoins ?? this.topCoins,
      coins: coins ?? this.coins,
      hasReachedEnd: hasReachedEnd ?? this.hasReachedEnd,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      failure: clearFailure ? null : failure ?? this.failure,
      nextPageFailure: clearNextPageFailure
          ? null
          : nextPageFailure ?? this.nextPageFailure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    mode,
    query,
    topCoins,
    coins,
    hasReachedEnd,
    isLoadingMore,
    isRefreshing,
    failure,
    nextPageFailure,
  ];
}
