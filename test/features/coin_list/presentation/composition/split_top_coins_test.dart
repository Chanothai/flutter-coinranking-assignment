import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/composition/split_top_coins.dart';

import '../../../../helpers/coin_factory.dart';

void main() {
  group('splitTopCoins', () {
    test(
      'lifts the first three coins of the first page into the section and '
      'leaves the remaining seven to the main list',
      () {
        final page = buildCoins(kCoinPageSize);

        final split = splitTopCoins(page);

        expect(split.top, page.take(kTopCoinCount));
        expect(split.rest, page.skip(kTopCoinCount));
        expect(split.top, hasLength(3));
        expect(split.rest, hasLength(7));
      },
    );

    test('never leaves a top coin behind in the main list', () {
      final page = buildCoins(kCoinPageSize);

      final split = splitTopCoins(page);

      // D1's whole point: the section is *excluded* from the list, so the same
      // coin can never be on screen twice.
      for (final coin in split.top) {
        expect(
          split.rest,
          isNot(contains(coin)),
          reason: '${coin.symbol} is in the Top-3 section and in the list',
        );
      }
      expect([...split.top, ...split.rest], page);
    });

    test('keeps the coins in the order the API ranked them', () {
      final page = buildCoins(kCoinPageSize);

      final split = splitTopCoins(page);

      expect(split.top.map((coin) => coin.rank), [1, 2, 3]);
      expect(split.rest.map((coin) => coin.rank), [4, 5, 6, 7, 8, 9, 10]);
    });

    test(
      'leaves the main list empty when the page holds exactly three coins',
      () {
        final page = buildCoins(3);

        final split = splitTopCoins(page);

        expect(split.top, page);
        expect(split.rest, isEmpty);
      },
    );

    test(
      'shows the whole page in the section when it is shorter than three',
      () {
        // A ranking of two coins is not realistic against Coinranking, but a
        // truncated page must degrade into a shorter section rather than throw.
        final page = buildCoins(2);

        final split = splitTopCoins(page);

        expect(split.top, page);
        expect(split.rest, isEmpty);
      },
    );

    test('returns two empty lists for an empty page', () {
      final split = splitTopCoins(const []);

      expect(split.top, isEmpty);
      expect(split.rest, isEmpty);
    });

    test('leaves the page it was given untouched', () {
      final page = buildCoins(kCoinPageSize);

      splitTopCoins(page);

      // The Bloc hands its response straight in; a split that consumed the
      // page would corrupt the very list it is describing.
      expect(page, hasLength(kCoinPageSize));
      expect(page, buildCoins(kCoinPageSize));
    });
  });
}
