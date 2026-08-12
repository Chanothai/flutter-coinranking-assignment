import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin_page.dart';

/// Coins per request, fixed at ten by task 1 of the assignment.
///
/// It is the default of [CoinRepository.getCoins] rather than a constant the
/// Bloc passes in, so the caller's "a short page means the end of the data"
/// rule (D1) and the request it is derived from can never drift apart.
const int kCoinPageSize = 10;

/// The only contract the presentation layer knows about.
///
/// Implementations throw a [Failure] subtype instead of returning a wrapper
/// type (DECISIONS.md D10); Blocs catch and place it in state.
abstract class CoinRepository {
  /// Fetches one page of coins.
  ///
  /// [search] switches the request to the `?search=` endpoint, which paginates
  /// exactly like the browse listing (task 5). Returns the page *and* the
  /// number of entries the API sent, because that — not the coin count — is
  /// what says whether there is another page ([CoinPage]). Throws a [Failure].
  Future<CoinPage> getCoins({
    required int offset,
    int limit = kCoinPageSize,
    String? search,
  });

  /// Fetches the detail payload for [uuid]. Throws a [Failure].
  Future<CoinDetail> getCoinDetail(String uuid);
}
