import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/presentation/composition/compose_list_items.dart';

import '../../../../helpers/coin_factory.dart';

/// The 1-based positions the invite rows ended up on — the exact thing task 7
/// specifies, expressed the way a reviewer counting rows on screen would.
List<int> invitePositionsIn(List<ListItem> items) => [
  for (var index = 0; index < items.length; index++)
    if (items[index] is InviteListItem) index + 1,
];

/// The coins that survived composition, in the order they are rendered.
List<Coin> coinsIn(List<ListItem> items) => [
  for (final item in items)
    if (item is CoinListItem) item.coin,
];

void main() {
  group('composeListItems', () {
    test(
      'puts an invite on 1-based rows 5, 10, 20, 40, 80 and 160 of a '
      '200-coin list, and on no other row',
      () {
        final items = composeListItems(buildCoins(200));

        // Asserted as the complete set, not as spot checks: an off-by-one
        // anywhere in the progression shows up here as an extra or a missing
        // position rather than slipping past a `contains`.
        expect(invitePositionsIn(items), [5, 10, 20, 40, 80, 160]);
      },
    );

    test(
      'doubles the gap between invites instead of repeating every five rows',
      () {
        final items = composeListItems(buildCoins(200));

        // The trap in gotcha #6: 5, 10, 20 also fits "+5, +10", and 15 is the
        // row a +5 progression would claim.
        for (final position in [15, 25, 30, 35, 45, 100, 120]) {
          expect(
            items[position - 1],
            isA<CoinListItem>(),
            reason: 'row $position is a coin, not an invite',
          );
        }
      },
    );

    test('keeps every coin, in the ranking order, once the invites are in', () {
      final coins = buildCoins(200);

      final items = composeListItems(coins);

      // Invites are *inserted*: nothing is dropped and nothing is overwritten.
      expect(coinsIn(items), coins);
      expect(items, hasLength(coins.length + 6));
    });

    test(
      'shifts the coins after an invite down a row rather than replacing them',
      () {
        final coins = buildCoins(12);

        final items = composeListItems(coins);

        // The whole composed shape, spelled out: four coins, the invite on
        // row 5, four more coins, the invite on row 10, then the rest.
        expect(items, [
          ...coins.take(4).map(CoinListItem.new),
          const InviteListItem(),
          ...coins.skip(4).take(4).map(CoinListItem.new),
          const InviteListItem(),
          ...coins.skip(8).map(CoinListItem.new),
        ]);
        // Read the other way round: the 5th coin was not consumed by the
        // invite, it moved to row 6.
        expect(items[5], CoinListItem(coins[4]));
        // And row 10's invite arrives after eight coins, not nine, because the
        // first invite already took a row.
        expect(items[10], CoinListItem(coins[8]));
      },
    );

    test('inserts no invite while the list is shorter than five coins', () {
      final coins = buildCoins(4);

      final items = composeListItems(coins);

      expect(invitePositionsIn(items), isEmpty);
      expect(items, coins.map(CoinListItem.new));
    });

    test(
      'inserts exactly one invite, on row 5, as soon as five coins exist',
      () {
        final coins = buildCoins(5);

        final items = composeListItems(coins);

        expect(invitePositionsIn(items), [5]);
        expect(items.last, CoinListItem(coins[4]));
      },
    );

    test('composes an empty list into no rows at all', () {
      expect(composeListItems(const []), isEmpty);
    });

    test(
      'gives search results the same invite rows as the ranking (task 7)',
      () {
        // Composition takes coins and nothing else — no mode, no flag — so a
        // page of results is composed by the very same code path.
        final results = buildCoins(200, startRank: 501);

        final items = composeListItems(results);

        expect(invitePositionsIn(items), [5, 10, 20, 40, 80, 160]);
        expect(coinsIn(items), results);
      },
    );

    test('puts the invite on row 5 of a short page of search results', () {
      final results = buildCoins(7, startRank: 501);

      final items = composeListItems(results);

      expect(invitePositionsIn(items), [5]);
      expect(coinsIn(items), results);
    });

    test('leaves the coins it was given untouched', () {
      final coins = buildCoins(20);

      composeListItems(coins);

      expect(coins, buildCoins(20));
    });
  });
}
