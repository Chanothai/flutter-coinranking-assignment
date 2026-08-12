import 'package:mobile_assignment/core/utils/json_parsing.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// Wire representation of a coin in `GET /v2/coins` and `GET /v2/coin/:uuid`.
///
/// Every field is parsed through the tolerant helpers in `json_parsing.dart`:
/// prices, market caps and changes arrive as strings, and `change`, `color`
/// and `iconUrl` may be null (`project-gotchas` #2).
class CoinDto {
  const CoinDto({
    required this.uuid,
    required this.symbol,
    required this.name,
    this.iconUrl,
    this.color,
    this.price,
    this.marketCap,
    this.change,
    this.rank,
  });

  /// Reads a coin object. Missing identifiers degrade to empty strings rather
  /// than throwing, so one malformed entry cannot fail a whole page.
  factory CoinDto.fromJson(Map<String, dynamic> json) {
    return CoinDto(
      uuid: toStringOrNull(json['uuid']) ?? '',
      symbol: toStringOrNull(json['symbol']) ?? '',
      name: toStringOrNull(json['name']) ?? '',
      iconUrl: toStringOrNull(json['iconUrl']),
      color: toStringOrNull(json['color']),
      price: toDoubleOrNull(json['price']),
      marketCap: toDoubleOrNull(json['marketCap']),
      change: toDoubleOrNull(json['change']),
      rank: toIntOrNull(json['rank']),
    );
  }

  final String uuid;
  final String symbol;
  final String name;
  final String? iconUrl;
  final String? color;
  final double? price;
  final double? marketCap;
  final double? change;
  final int? rank;

  /// Converts to the domain entity the rest of the app uses.
  Coin toEntity() => Coin(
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
