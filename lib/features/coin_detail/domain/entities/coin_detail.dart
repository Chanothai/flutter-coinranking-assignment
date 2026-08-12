import 'package:equatable/equatable.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// The coin detail payload: everything the list already knows, plus the two
/// fields only `GET /v2/coin/:uuid` returns (D8).
class CoinDetail extends Equatable {
  const CoinDetail({required this.coin, this.description, this.websiteUrl});

  /// The shared coin data (icon, name, symbol, price, market cap, change).
  final Coin coin;

  /// Long description; null renders as "No description".
  final String? description;

  /// Official website; null hides the "Read more" link.
  final String? websiteUrl;

  @override
  List<Object?> get props => [coin, description, websiteUrl];
}
