import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/features/coin_list/data/dtos/coin_dto.dart';

import '../../../../helpers/fixture_reader.dart';

List<Map<String, dynamic>> _coinsFrom(String fixtureName) {
  final data = fixtureJson(fixtureName)['data'] as Map<String, dynamic>;
  return (data['coins'] as List).cast<Map<String, dynamic>>();
}

void main() {
  group('CoinDto.fromJson on the captured coins list', () {
    late List<Map<String, dynamic>> coins;

    setUp(() => coins = _coinsFrom('coins_list.json'));

    test('parses every coin of a real page without throwing', () {
      final dtos = coins.map(CoinDto.fromJson).toList();

      expect(dtos, hasLength(10));
      expect(dtos.map((dto) => dto.symbol).take(3), ['BTC', 'ETH', 'USDT']);
    });

    test('converts the string-typed numerics into doubles', () {
      final bitcoin = CoinDto.fromJson(coins.first);

      expect(bitcoin.price, 63750.985607528186);
      expect(bitcoin.marketCap, 1279419486422.0);
      expect(bitcoin.change, -0.46);
      expect(bitcoin.rank, 1);
    });

    test('keeps the raw colour string for the widget layer to parse', () {
      final sol = coins
          .map(CoinDto.fromJson)
          .firstWhere(
            (dto) => dto.symbol == 'SOL',
          );

      // Three-digit shorthand, straight from the API.
      expect(sol.color, '#000');
    });

    test('maps to a domain entity with identical values', () {
      final dto = CoinDto.fromJson(coins.first);
      final coin = dto.toEntity();

      expect(coin.uuid, dto.uuid);
      expect(coin.symbol, dto.symbol);
      expect(coin.name, dto.name);
      expect(coin.iconUrl, dto.iconUrl);
      expect(coin.color, dto.color);
      expect(coin.price, dto.price);
      expect(coin.marketCap, dto.marketCap);
      expect(coin.change, dto.change);
      expect(coin.rank, dto.rank);
    });
  });

  group('CoinDto.fromJson on the captured search results', () {
    late List<Map<String, dynamic>> coins;

    setUp(() => coins = _coinsFrom('coins_search.json'));

    test('parses the search payload through the same path as the list', () {
      final dtos = coins.map(CoinDto.fromJson).toList();

      expect(dtos, hasLength(28));
      expect(dtos.first.symbol, 'BTC');
    });

    test('tolerates the coins whose colour is null', () {
      final withoutColour = coins
          .map(CoinDto.fromJson)
          .where((dto) => dto.color == null);

      expect(withoutColour, isNotEmpty);
    });

    test('parses an exponent-notation price such as BTT', () {
      final btt = coins
          .map(CoinDto.fromJson)
          .firstWhere(
            (dto) => dto.symbol == 'BTT',
          );

      expect(btt.price, closeTo(2.63134453917e-7, 1e-18));
    });
  });

  group('CoinDto.fromJson on malformed input', () {
    test('returns nulls instead of throwing when fields are missing', () {
      final dto = CoinDto.fromJson(const <String, dynamic>{});

      expect(dto.uuid, isEmpty);
      expect(dto.symbol, isEmpty);
      expect(dto.name, isEmpty);
      expect(dto.iconUrl, isNull);
      expect(dto.color, isNull);
      expect(dto.price, isNull);
      expect(dto.marketCap, isNull);
      expect(dto.change, isNull);
      expect(dto.rank, isNull);
    });

    test('returns a null price when the API sends non-numeric text', () {
      final dto = CoinDto.fromJson(const <String, dynamic>{
        'uuid': 'x',
        'symbol': 'X',
        'name': 'X coin',
        'price': 'n/a',
      });

      expect(dto.price, isNull);
    });
  });
}
