import 'package:mobile_assignment/core/network/failure_mapper.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_list/data/data_sources/coin_remote_data_source.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin_page.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';

/// Maps wire DTOs onto domain entities and guarantees that everything leaving
/// the data layer is either a value or a `Failure` (D10).
class CoinRepositoryImpl implements CoinRepository {
  const CoinRepositoryImpl({required this.remoteDataSource});

  final CoinRemoteDataSource remoteDataSource;

  @override
  Future<CoinPage> getCoins({
    required int offset,
    int limit = kCoinPageSize,
    String? search,
  }) async {
    try {
      final page = await remoteDataSource.fetchCoins(
        offset: offset,
        limit: limit,
        search: search,
      );
      return CoinPage(
        coins: page.coins.map((dto) => dto.toEntity()).toList(),
        receivedCount: page.receivedCount,
      );
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<CoinDetail> getCoinDetail(String uuid) async {
    try {
      final dto = await remoteDataSource.fetchCoinDetail(uuid);
      return dto.toEntity();
    } on Object catch (error) {
      throw mapError(error);
    }
  }
}
