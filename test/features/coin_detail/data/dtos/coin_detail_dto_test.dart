import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/features/coin_detail/data/dtos/coin_detail_dto.dart';

import '../../../../helpers/fixture_reader.dart';

Map<String, dynamic> _coinFrom(String fixtureName) {
  final data = fixtureJson(fixtureName)['data'] as Map<String, dynamic>;
  return data['coin'] as Map<String, dynamic>;
}

void main() {
  group('CoinDetailDto.fromJson on the captured Bitcoin detail', () {
    late CoinDetailDto dto;

    setUp(
      () => dto = CoinDetailDto.fromJson(_coinFrom('coin_detail_btc.json')),
    );

    test('parses the fields only the detail endpoint returns', () {
      expect(dto.description, startsWith('Bitcoin is the first'));
      expect(dto.websiteUrl, 'https://bitcoin.org');
    });

    test('parses the shared coin fields through CoinDto', () {
      expect(dto.coin.uuid, 'Qwsogvtv82FCd');
      expect(dto.coin.symbol, 'BTC');
      expect(dto.coin.name, 'Bitcoin');
      expect(dto.coin.color, '#f7931A');
      expect(dto.coin.price, 63752.738492696895);
      expect(dto.coin.marketCap, 1279454665101.0);
      expect(dto.coin.change, -0.45);
    });

    test('maps to a domain entity carrying the same coin', () {
      final detail = dto.toEntity();

      expect(detail.coin.uuid, 'Qwsogvtv82FCd');
      expect(detail.description, dto.description);
      expect(detail.websiteUrl, dto.websiteUrl);
    });
  });

  group('CoinDetailDto.fromJson on a coin with nulls everywhere', () {
    late CoinDetailDto dto;

    setUp(
      () => dto = CoinDetailDto.fromJson(_coinFrom('coin_detail_nulls.json')),
    );

    test('leaves the description null so the UI can show "No description"', () {
      expect(dto.description, isNull);
    });

    test('leaves the website null so the UI can hide "Read more"', () {
      expect(dto.websiteUrl, isNull);
    });

    test('leaves colour and icon null for the placeholder fallbacks', () {
      expect(dto.coin.color, isNull);
      expect(dto.coin.iconUrl, isNull);
    });

    test('turns a non-numeric price into null rather than throwing', () {
      expect(dto.coin.price, isNull);
      expect(dto.coin.marketCap, isNull);
      expect(dto.coin.change, isNull);
      expect(dto.coin.rank, isNull);
    });

    test('still exposes the identifiers the sheet needs', () {
      expect(dto.coin.uuid, 'zNZHO_Sjf');
      expect(dto.coin.symbol, 'NULLCOIN');
      expect(dto.coin.name, 'Null Coin');
    });
  });
}
