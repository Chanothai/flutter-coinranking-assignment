import 'package:flutter/material.dart';
import 'package:mobile_assignment/core/utils/market_cap_formatter.dart';
import 'package:mobile_assignment/core/utils/price_formatter.dart';
import 'package:mobile_assignment/core/widgets/coin_icon.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/change_badge.dart';

/// One coin in the main list, laid out as design `01-1.png`: icon, symbol in
/// bold over a grey market cap, then the price right-aligned against the change
/// pill on the far right.
///
/// Every value is rendered through a formatter from `core/utils/`, so the row
/// contains no arithmetic and no null handling of its own.
class CoinRow extends StatelessWidget {
  const CoinRow({required this.coin, this.onTap, super.key});

  final Coin coin;

  /// Opens the detail sheet. Null until slice 4 wires it up.
  final VoidCallback? onTap;

  /// Where the hairline separator starts: past the icon, under the symbol.
  static const double dividerIndent = _horizontalPadding + kCoinIconSize + _gap;

  static const double _horizontalPadding = 16;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: 14,
        ),
        child: Row(
          children: [
            CoinIcon(iconUrl: coin.iconUrl),
            const SizedBox(width: _gap),
            // Flex ratios rather than fixed widths: the row has to survive a
            // 1.3 text scale and a landscape tablet without overflowing.
            Expanded(
              flex: 5,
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
                    formatMarketCap(coin.marketCap),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _gap),
            Expanded(
              flex: 4,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      formatPrice(coin.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChangeBadge(change: coin.change),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
