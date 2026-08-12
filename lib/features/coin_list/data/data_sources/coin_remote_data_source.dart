import 'package:dio/dio.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/network/failure_mapper.dart';
import 'package:mobile_assignment/features/coin_detail/data/dtos/coin_detail_dto.dart';
import 'package:mobile_assignment/features/coin_list/data/dtos/coin_dto.dart';

/// A parsed page of coins together with the number of entries the response
/// carried, which can be larger when one of them was not a coin object.
///
/// A record rather than a class: it exists only to carry two values across the
/// one call from the repository into the data source, and the domain has its
/// own named type (`CoinPage`) for the same pair.
typedef CoinDtoPage = ({List<CoinDto> coins, int receivedCount});

/// Talks to the Coinranking v2 endpoints. The only place `dio` is imported
/// outside `core/network`.
abstract class CoinRemoteDataSource {
  /// `GET /coins` — or `GET /coins?search=` when [search] is set. Both paths
  /// paginate, so [offset] and [limit] always travel with the request.
  Future<CoinDtoPage> fetchCoins({
    required int offset,
    required int limit,
    String? search,
  });

  /// `GET /coin/:uuid`.
  Future<CoinDetailDto> fetchCoinDetail(String uuid);
}

class CoinRemoteDataSourceImpl implements CoinRemoteDataSource {
  const CoinRemoteDataSourceImpl({required this.dio});

  final Dio dio;

  @override
  Future<CoinDtoPage> fetchCoins({
    required int offset,
    required int limit,
    String? search,
  }) async {
    return _guard(() async {
      final query = <String, dynamic>{'limit': limit, 'offset': offset};
      final trimmedSearch = search?.trim();
      if (trimmedSearch != null && trimmedSearch.isNotEmpty) {
        query['search'] = trimmedSearch;
      }

      final response = await dio.get<dynamic>(
        '/coins',
        queryParameters: query,
      );
      final coins = _envelopeData(response.data)['coins'];
      if (coins is! List) throw const ParsingFailure();

      // An entry that is not a coin object is skipped rather than failing the
      // page, but the caller is still told how long the page was: pagination
      // ends on the API's count, never on how many coins survived parsing (D1).
      return (
        coins: coins
            .whereType<Map<String, dynamic>>()
            .map(CoinDto.fromJson)
            .toList(),
        receivedCount: coins.length,
      );
    });
  }

  @override
  Future<CoinDetailDto> fetchCoinDetail(String uuid) async {
    return _guard(() async {
      final response = await dio.get<dynamic>('/coin/$uuid');
      final coin = _envelopeData(response.data)['coin'];
      if (coin is! Map<String, dynamic>) throw const ParsingFailure();

      return CoinDetailDto.fromJson(coin);
    });
  }

  /// Runs [request] and translates anything it throws into the [Failure]
  /// taxonomy (D4), so callers never see a `DioException`.
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  /// Unwraps the `{"status": "...", "data": {...}}` envelope.
  ///
  /// A body without a `status` field is not a Coinranking response at all, so
  /// it is a parsing problem; a body that reports a status other than
  /// `success` is the server refusing the request (D4).
  Map<String, dynamic> _envelopeData(Object? body) {
    if (body is! Map<String, dynamic>) throw const ParsingFailure();

    final status = body['status'];
    if (status == null) throw const ParsingFailure();
    if (status != 'success') throw const ServerFailure();

    final data = body['data'];
    if (data is! Map<String, dynamic>) throw const ParsingFailure();
    return data;
  }
}
