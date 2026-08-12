import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/features/coin_list/data/data_sources/coin_remote_data_source.dart';
import 'package:mobile_assignment/features/coin_list/data/repositories/coin_repository_impl.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixture_reader.dart';

class _MockDio extends Mock implements Dio {}

RequestOptions _options(String path) => RequestOptions(path: path);

Response<dynamic> _ok(String path, Object? body) => Response<dynamic>(
  requestOptions: _options(path),
  statusCode: 200,
  data: body,
);

void main() {
  late _MockDio dio;
  late CoinRepository repository;

  setUp(() {
    dio = _MockDio();
    repository = CoinRepositoryImpl(
      remoteDataSource: CoinRemoteDataSourceImpl(dio: dio),
    );
  });

  void stubCoins(Object? body) {
    when(
      () => dio.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => _ok('/coins', body));
  }

  void stubCoinsError(DioException error) {
    when(
      () => dio.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(error);
  }

  group('CoinRepositoryImpl.getCoins', () {
    test('returns the coins of a real page as domain entities', () async {
      stubCoins(fixtureJson('coins_list.json'));

      final page = await repository.getCoins(offset: 0);

      expect(page.coins, hasLength(10));
      expect(page.receivedCount, 10);
      expect(page.coins.first.symbol, 'BTC');
      expect(page.coins.first.price, 63750.985607528186);
      expect(page.coins.first.rank, 1);
    });

    test('requests the page with the given limit and offset', () async {
      stubCoins(fixtureJson('coins_list.json'));

      await repository.getCoins(offset: 20);

      final captured = verify(
        () => dio.get<dynamic>(
          captureAny(),
          queryParameters: captureAny(named: 'queryParameters'),
        ),
      ).captured;

      expect(captured[0], '/coins');
      expect(captured[1], {'limit': 10, 'offset': 20});
    });

    test('adds the search parameter while keeping pagination', () async {
      stubCoins(fixtureJson('coins_search.json'));

      final page = await repository.getCoins(offset: 10, search: 'bit');

      final captured = verify(
        () => dio.get<dynamic>(
          any(),
          queryParameters: captureAny(named: 'queryParameters'),
        ),
      ).captured.single;

      expect(captured, {'limit': 10, 'offset': 10, 'search': 'bit'});
      expect(page.coins, hasLength(28));
    });

    test('omits the search parameter for a blank query', () async {
      stubCoins(fixtureJson('coins_list.json'));

      await repository.getCoins(offset: 0, search: '   ');

      final captured =
          verify(
                () => dio.get<dynamic>(
                  any(),
                  queryParameters: captureAny(named: 'queryParameters'),
                ),
              ).captured.single
              as Map<String, dynamic>;

      expect(captured.containsKey('search'), isFalse);
    });

    test('throws a rate limit failure on HTTP 429', () async {
      stubCoinsError(
        DioException(
          requestOptions: _options('/coins'),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: _options('/coins'),
            statusCode: 429,
          ),
        ),
      );

      expect(
        () => repository.getCoins(offset: 0),
        throwsA(const RateLimitFailure()),
      );
    });

    test('throws a network failure on a receive timeout', () async {
      stubCoinsError(
        DioException(
          requestOptions: _options('/coins'),
          type: DioExceptionType.receiveTimeout,
        ),
      );

      expect(
        () => repository.getCoins(offset: 0),
        throwsA(const NetworkFailure()),
      );
    });

    test('throws a server failure when a 200 reports an unsuccessful '
        'status', () async {
      stubCoins({'status': 'fail', 'type': 'RATE_LIMIT_EXCEEDED'});

      expect(
        () => repository.getCoins(offset: 0),
        throwsA(const ServerFailure()),
      );
    });

    test(
      'throws a parsing failure when the body is not the API envelope',
      () async {
        stubCoins('<html>gateway</html>');

        expect(
          () => repository.getCoins(offset: 0),
          throwsA(const ParsingFailure()),
        );
      },
    );

    test('throws a parsing failure when coins is not a list', () async {
      stubCoins({
        'status': 'success',
        'data': {'coins': 'nope'},
      });

      expect(
        () => repository.getCoins(offset: 0),
        throwsA(const ParsingFailure()),
      );
    });

    test('skips entries that are not coin objects rather than failing the '
        'page', () async {
      stubCoins({
        'status': 'success',
        'data': {
          'coins': [
            {'uuid': 'a', 'symbol': 'A', 'name': 'A coin', 'price': '1.5'},
            'garbage',
          ],
        },
      });

      final page = await repository.getCoins(offset: 0);

      expect(page.coins, hasLength(1));
      expect(page.coins.single.price, 1.5);
    });

    test('reports how many entries the API sent, not how many survived '
        'parsing', () async {
      // The count the caller ends the list on (D1). Dropping the unusable
      // entry *and* the page length with it would tell a full page of ten
      // apart from the last page of nine — and stop pagination for good.
      stubCoins({
        'status': 'success',
        'data': {
          'coins': [
            for (var i = 0; i < 9; i++)
              {'uuid': 'coin-$i', 'symbol': 'C$i', 'name': 'Coin $i'},
            'garbage',
          ],
        },
      });

      final page = await repository.getCoins(offset: 0);

      expect(page.coins, hasLength(9));
      expect(page.receivedCount, 10);
    });
  });

  group('CoinRepositoryImpl.getCoinDetail', () {
    void stubDetail(Object? body) {
      when(
        () => dio.get<dynamic>(any()),
      ).thenAnswer((_) async => _ok('/coin/Qwsogvtv82FCd', body));
    }

    test('returns the detail entity for a real payload', () async {
      stubDetail(fixtureJson('coin_detail_btc.json'));

      final detail = await repository.getCoinDetail('Qwsogvtv82FCd');

      expect(detail.coin.symbol, 'BTC');
      expect(detail.websiteUrl, 'https://bitcoin.org');
      expect(detail.description, isNotNull);
    });

    test('requests the coin endpoint with the uuid in the path', () async {
      stubDetail(fixtureJson('coin_detail_btc.json'));

      await repository.getCoinDetail('Qwsogvtv82FCd');

      verify(() => dio.get<dynamic>('/coin/Qwsogvtv82FCd')).called(1);
    });

    test(
      'keeps null description and website for a coin without content',
      () async {
        stubDetail(fixtureJson('coin_detail_nulls.json'));

        final detail = await repository.getCoinDetail('zNZHO_Sjf');

        expect(detail.description, isNull);
        expect(detail.websiteUrl, isNull);
        expect(detail.coin.price, isNull);
      },
    );

    test(
      'throws a client failure on HTTP 401 so the key message can be shown',
      () async {
        when(() => dio.get<dynamic>(any())).thenThrow(
          DioException(
            requestOptions: _options('/coin/x'),
            type: DioExceptionType.badResponse,
            response: Response<dynamic>(
              requestOptions: _options('/coin/x'),
              statusCode: 401,
            ),
          ),
        );

        expect(
          () => repository.getCoinDetail('x'),
          throwsA(const ClientFailure()),
        );
      },
    );

    test('throws a parsing failure when the coin object is missing', () async {
      stubDetail({
        'status': 'success',
        'data': <String, dynamic>{},
      });

      expect(
        () => repository.getCoinDetail('x'),
        throwsA(const ParsingFailure()),
      );
    });
  });
}
