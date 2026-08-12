import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// Builds a deterministic page of coins for Bloc and composition tests.
///
/// Identity is encoded in every field ([startRank] onwards) so an assertion
/// failure names the coin that ended up in the wrong slot, and so an accidental
/// duplicate page is visible as a repeated rank rather than as a length change.
List<Coin> buildCoins(int count, {int startRank = 1}) {
  return List<Coin>.generate(count, (index) {
    final rank = startRank + index;
    return Coin(
      uuid: 'coin-$rank',
      symbol: 'C$rank',
      name: 'Coin $rank',
      iconUrl: 'https://cdn.coinranking.com/icons/coin-$rank.svg',
      color: '#123456',
      price: rank * 10.0,
      marketCap: rank * 1e9,
      change: rank.isEven ? 1.5 : -1.5,
      rank: rank,
    );
  });
}
