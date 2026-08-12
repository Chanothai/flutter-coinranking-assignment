import 'package:equatable/equatable.dart';

/// A coin as the list and the detail sheet need it.
///
/// Plain value object: no JSON, no formatting, no colours. Every number is
/// nullable because the API may omit it or send something unparseable
/// (`project-gotchas` #2); the presentation layer owns the fallbacks.
class Coin extends Equatable {
  const Coin({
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

  /// Coinranking identifier, used to fetch the detail payload.
  final String uuid;

  /// Ticker, e.g. `BTC`.
  final String symbol;

  /// Display name, e.g. `Bitcoin`.
  final String name;

  /// Icon URL; may be `.svg` or `.png`, or missing entirely (D5).
  final String? iconUrl;

  /// Brand colour as sent by the API (`#f7931A`, `#000`, or null).
  final String? color;

  /// Current price in USD.
  final double? price;

  /// Market capitalisation in USD.
  final double? marketCap;

  /// 24h change in percent; negative means down.
  final double? change;

  /// Position in the Coinranking ranking, 1-based.
  final int? rank;

  @override
  List<Object?> get props => [
    uuid,
    symbol,
    name,
    iconUrl,
    color,
    price,
    marketCap,
    change,
    rank,
  ];
}
