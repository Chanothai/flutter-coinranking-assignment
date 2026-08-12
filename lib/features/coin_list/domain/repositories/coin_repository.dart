import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// The only contract the presentation layer knows about.
///
/// Implementations throw a [Failure] subtype instead of returning a wrapper
/// type (DECISIONS.md D10); Blocs catch and place it in state.
abstract class CoinRepository {
  /// Fetches one page of coins.
  ///
  /// [search] switches the request to the `?search=` endpoint, which paginates
  /// exactly like the browse listing (task 5). Throws a [Failure].
  Future<List<Coin>> getCoins({
    required int offset,
    int limit = 10,
    String? search,
  });

  /// Fetches the detail payload for [uuid]. Throws a [Failure].
  Future<CoinDetail> getCoinDetail(String uuid);
}
