import 'package:mobile_assignment/core/utils/json_parsing.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_list/data/dtos/coin_dto.dart';

/// Wire representation of `GET /v2/coin/:uuid` → `data.coin`.
///
/// Reuses [CoinDto] for the fields the list already carries and adds the two
/// that only the detail endpoint returns; both of them are nullable in
/// practice (`project-gotchas` #2).
class CoinDetailDto {
  const CoinDetailDto({required this.coin, this.description, this.websiteUrl});

  /// Reads the `coin` object of the detail envelope.
  factory CoinDetailDto.fromJson(Map<String, dynamic> json) {
    return CoinDetailDto(
      coin: CoinDto.fromJson(json),
      description: toStringOrNull(json['description']),
      websiteUrl: toStringOrNull(json['websiteUrl']),
    );
  }

  final CoinDto coin;
  final String? description;
  final String? websiteUrl;

  /// Converts to the domain entity the detail Bloc consumes.
  CoinDetail toEntity() => CoinDetail(
    coin: coin.toEntity(),
    description: description,
    websiteUrl: websiteUrl,
  );
}
