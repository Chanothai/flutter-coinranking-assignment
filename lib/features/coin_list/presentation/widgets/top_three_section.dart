import 'package:flutter/material.dart';
import 'package:mobile_assignment/core/utils/price_formatter.dart';
import 'package:mobile_assignment/core/widgets/coin_icon.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/change_badge.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/coin_row.dart';

/// The Top-3 section above the ranking (task 6, design `06-1.png`).
///
/// It is a **header, not a list row**: it sits outside the `ListView` and
/// outside `composeListItems`, so it can never shift the invite positions
/// task 7 specifies (D2). Which coins it shows is decided in the Bloc by
/// `splitTopCoins` (D1) — this widget only lays them out, and renders nothing
/// at all when there are no top coins, which is what hides it while a search is
/// running (D3).
class TopThreeSection extends StatelessWidget {
  const TopThreeSection({required this.coins, this.onCoinTap, super.key});

  /// Ranks 1–3, already lifted out of the main list.
  final List<Coin> coins;

  /// Opens the detail sheet for a card, exactly as a row does (task 2).
  final void Function(Coin coin)? onCoinTap;

  /// Space between two cards, and the gap the outer padding matches.
  static const double _cardGap = 8;

  @override
  Widget build(BuildContext context) {
    if (coins.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CoinRow.horizontalPadding,
        4,
        CoinRow.horizontalPadding,
        12,
      ),
      child: IntrinsicHeight(
        // The three cards take the height of the tallest rather than each
        // sizing to its own text, so a longer price on one card cannot leave
        // its neighbours shorter.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < coins.length; index++) ...[
              // Equal shares of whatever width there is: three cards on a
              // phone and three on a tablet, with no fixed widths to overflow
              // (gotcha #9).
              Expanded(
                child: _TopCoinCard(coin: coins[index], onTap: onCoinTap),
              ),
              // Indexed rather than compared by value: two coins that happen to
              // be equal must not collapse the gap between their cards.
              if (index < coins.length - 1) const SizedBox(width: _cardGap),
            ],
          ],
        ),
      ),
    );
  }
}

/// One card: icon, symbol, price and the change pill, as design `06-1.png`.
class _TopCoinCard extends StatelessWidget {
  const _TopCoinCard({required this.coin, this.onTap});

  final Coin coin;
  final void Function(Coin coin)? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      // `#F7F2FA` in the design, which is this scheme's `surfaceContainerLow`
      // against its `#FEF7FF` surface — the token, not a sampled literal.
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap == null ? null : () => onTap!(coin),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CoinIcon(iconUrl: coin.iconUrl, size: 32),
              const SizedBox(height: 8),
              Text(
                coin.symbol,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatPrice(coin.price),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              // A card is a third of the screen wide, so the pill is the one
              // child that can genuinely run out of room — at a 1.3 text scale,
              // on a narrow phone, with a four-digit change. Scaling it down
              // keeps the arrow and the number rather than clipping either.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: ChangeBadge(change: coin.change),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
