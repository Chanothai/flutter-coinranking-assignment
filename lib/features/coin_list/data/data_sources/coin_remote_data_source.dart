import 'package:dio/dio.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/network/failure_mapper.dart';
import 'package:mobile_assignment/features/coin_detail/data/dtos/coin_detail_dto.dart';
import 'package:mobile_assignment/features/coin_list/data/dtos/coin_dto.dart';

/// Talks to the Coinranking v2 endpoints. The only place `dio` is imported
/// outside `core/network`.
abstract class CoinRemoteDataSource {
  /// `GET /coins` — or `GET /coins?search=` when [search] is set. Both paths
  /// paginate, so [offset] and [limit] always travel with the request.
  Future<List<CoinDto>> fetchCoins({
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
  Future<List<CoinDto>> fetchCoins({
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

      return coins
          .whereType<Map<String, dynamic>>()
          .map(CoinDto.fromJson)
          .toList();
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
