import 'package:flutter/material.dart';
import 'package:mobile_assignment/core/utils/market_cap_formatter.dart';
import 'package:mobile_assignment/core/utils/price_formatter.dart';
import 'package:mobile_assignment/core/widgets/coin_icon.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/change_badge.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// One coin in the main list, laid out as design `01-1.png`: icon, symbol in
/// bold over a grey market cap, then the price right-aligned against the change
/// pill on the far right.
///
/// Every value is rendered through a formatter from `core/utils/`, so the row
/// contains no arithmetic and no null handling of its own.
class CoinRow extends StatelessWidget {
  const CoinRow({required this.coin, this.onTap, super.key});

  final Coin coin;

  /// Opens the detail sheet (task 2). Null makes the row inert.
  final VoidCallback? onTap;

  /// Where the hairline separator starts: past the icon, under the symbol.
  static const double dividerIndent = horizontalPadding + kCoinIconSize + gap;

  /// Padding between a row's content and the edges of the screen. Public so the
  /// invite row can line its icon and title up with the coin rows it sits
  /// between instead of guessing the same numbers.
  static const double horizontalPadding = 16;

  /// Space between the icon and the text beside it.
  static const double gap = 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 14,
        ),
        child: Row(
          children: [
            CoinIcon(iconUrl: coin.iconUrl),
            const SizedBox(width: gap),
            // The only flexible child, deliberately: the price and the change
            // pill are laid out at their natural width first and the symbol
            // column absorbs whatever is left. Giving the price a flex share
            // instead truncates real prices ("$63…") on a normal phone, and a
            // fixed width for either would break at a 1.3 text scale.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    coin.symbol,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    formatMarketCap(l10n, coin.marketCap),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: gap),
            Text(
              formatPrice(coin.price),
              maxLines: 1,
              textAlign: TextAlign.end,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            ChangeBadge(change: coin.change),
          ],
        ),
      ),
    );
  }
}
