import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin_page.dart';

/// A single coin, close to what the API returns for Bitcoin.
///
/// [iconUrl] is null by default: a widget test that renders a real URL would
/// reach for the network, which `flutter_test` blocks, so the icon falls back
/// to its placeholder instead.
Coin buildCoin({
  String uuid = 'Qwsogvtv82FCd',
  String symbol = 'BTC',
  String name = 'Bitcoin',
  String? iconUrl,
  String? color = '#f7931A',
  double? price = 123405.98,
  double? marketCap = 2.46e12,
  double? change = -1.01,
  int? rank = 1,
}) {
  return Coin(
    uuid: uuid,
    symbol: symbol,
    name: name,
    iconUrl: iconUrl,
    color: color,
    price: price,
    marketCap: marketCap,
    change: change,
    rank: rank,
  );
}

/// A detail payload whose two nullable fields (`project-gotchas` #2) are set
/// explicitly by the caller, because they are what the detail tests are about.
CoinDetail buildCoinDetail({
  Coin? coin,
  String? description = 'Bitcoin is a digital currency with a finite supply.',
  String? websiteUrl = 'https://bitcoin.org',
}) {
  return CoinDetail(
    coin: coin ?? buildCoin(),
    description: description,
    websiteUrl: websiteUrl,
  );
}

/// Wraps [coins] as the repository returns them.
///
/// [receivedCount] defaults to the coin count — the normal case, where the API
/// sent nothing the parser had to drop. Pass it explicitly to describe a page
/// that arrived full but lost an entry on the way in.
CoinPage buildPage(List<Coin> coins, {int? receivedCount}) =>
    CoinPage(coins: coins, receivedCount: receivedCount ?? coins.length);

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
