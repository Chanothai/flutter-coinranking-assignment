import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/utils/external_url.dart';
import 'package:mobile_assignment/core/utils/failure_message.dart';
import 'package:mobile_assignment/core/utils/hex_color.dart';
import 'package:mobile_assignment/core/utils/market_cap_formatter.dart';
import 'package:mobile_assignment/core/utils/price_formatter.dart';
import 'package:mobile_assignment/core/widgets/coin_icon.dart';
import 'package:mobile_assignment/core/widgets/error_retry_view.dart';
import 'package:mobile_assignment/core/widgets/loading_indicator.dart';
import 'package:mobile_assignment/core/widgets/max_content_width.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_bloc.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/widgets/read_more_link.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
// Presentation-to-presentation reuse: the pill is the same component the list
// row uses, so the two screens can never disagree about what "down" looks like.
import 'package:mobile_assignment/features/coin_list/presentation/widgets/change_badge.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// Opens the coin detail as a modal bottom sheet over the dimmed list (D8,
/// design `02-1.png`).
///
/// The Bloc is created here and dies with the route, so the sheet owns exactly
/// one request and closing it leaves the list's scroll position and pagination
/// untouched (ARCHITECTURE.md §3).
Future<void> showCoinDetailSheet({
  required BuildContext context,
  required String uuid,
}) {
  // Resolved from the list's context before the route is pushed: the sheet is
  // then independent of where the provider tree happens to be.
  final repository = context.read<CoinRepository>();

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    // Lets the sheet grow with a long description instead of clipping it at
    // half the screen, and keeps it under the status bar.
    isScrollControlled: true,
    useSafeArea: true,
    // On a tablet the sheet is a centred column, not a full-bleed slab (D8).
    constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
    builder: (_) => BlocProvider(
      create: (_) =>
          CoinDetailBloc(repository: repository, uuid: uuid)
            ..add(const CoinDetailRequested()),
      child: const CoinDetailSheet(),
    ),
  );
}

/// The body of the detail sheet: loading, error-with-retry, or the coin.
///
/// Public so the two required widget tests can pump it with a Bloc of their own
/// instead of driving a modal route.
class CoinDetailSheet extends StatelessWidget {
  const CoinDetailSheet({super.key});

  /// Height reserved for the sheet's own spinner, so the sheet does not open at
  /// zero height and jump once the data lands.
  static const double _loadingHeight = 180;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: BlocBuilder<CoinDetailBloc, CoinDetailState>(
        builder: (context, state) {
          switch (state.status) {
            case CoinDetailStatus.initial:
            case CoinDetailStatus.loading:
              return const SizedBox(
                height: _loadingHeight,
                child: LoadingIndicator(),
              );
            case CoinDetailStatus.failure:
              // The error stays *inside* the sheet: the list behind it is still
              // perfectly usable, so a full-screen error would be a lie.
              return ErrorRetryView(
                message: failureMessage(
                  AppLocalizations.of(context),
                  state.failure ?? const UnknownFailure(),
                ),
                onRetry: () => context.read<CoinDetailBloc>().add(
                  const CoinDetailRetried(),
                ),
              );
            case CoinDetailStatus.success:
              final detail = state.detail;
              return detail == null
                  ? const SizedBox(
                      height: _loadingHeight,
                      child: LoadingIndicator(),
                    )
                  : _CoinDetailContent(detail: detail);
          }
        },
      ),
    );
  }
}

/// The loaded sheet (task 2): icon, tinted name, symbol, change pill, price,
/// market cap, description and the optional "Read more" link.
class _CoinDetailContent extends StatelessWidget {
  const _CoinDetailContent({required this.detail});

  final CoinDetail detail;

  /// Matches the design's margin and the list row's own horizontal padding, so
  /// the sheet's icon lands under the row's icon.
  static const double _horizontalPadding = 16;

  /// Roughly 1.6× a list-row icon, as in `02-1.png`.
  static const double _iconSize = 64;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final coin = detail.coin;

    final description = detail.description?.trim();
    // The website is validated before it can be rendered, so an unusable URL
    // means no link at all rather than a dead button (task 2 + M4).
    final website = parseExternalUrl(detail.websiteUrl);

    // Scrollable so a long description — or a 1.3 text scale — extends the
    // sheet up to the safe area and then scrolls instead of overflowing.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        _horizontalPadding,
        4,
        _horizontalPadding,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CoinIcon(iconUrl: coin.iconUrl, size: _iconSize),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NameLine(coin: coin),
                    const SizedBox(height: 2),
                    _LabelledValue(
                      label: l10n.detailPriceLabel,
                      value: formatPrice(coin.price),
                    ),
                    _LabelledValue(
                      label: l10n.detailMarketCapLabel,
                      value: formatMarketCap(l10n, coin.marketCap),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ChangeBadge(change: coin.change),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            // `description` is null for many small coins and empty for a few
            // (`project-gotchas` #2); both read as "there is none" (task 2).
            description == null || description.isEmpty
                ? l10n.noDescription
                : description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (website != null) ReadMoreLink(url: website),
        ],
      ),
    );
  }
}

/// `Bitcoin (BTC)` — the name in the coin's own colour, the symbol in grey.
///
/// The parentheses are punctuation around two pieces of API data, not a
/// sentence, and the two spans carry different styles — so they stay spans
/// rather than becoming one ARB message with `{name}` and `{symbol}`.
class _NameLine extends StatelessWidget {
  const _NameLine({required this.coin});

  final Coin coin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: coin.name,
            // This is task 2's "color" requirement: the API's `color` field
            // tints the coin's name, parsed by `hexToColor`, which falls back
            // to a neutral grey when the API sends null or garbage — it does
            // send null for real coins (`coins_search.json`).
            style: theme.textTheme.titleLarge?.copyWith(
              color: hexToColor(coin.color),
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text: ' (${coin.symbol})',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// One `Label: value` line, the label bold as in the design.
///
/// [label] is a whole ARB message including its colon, so a translator owns the
/// punctuation; only the separating space is added here. The label and the
/// value are not merged into a single parameterized message because the design
/// renders them in two different weights, which needs two spans.
class _LabelledValue extends StatelessWidget {
  const _LabelledValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleMedium;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: style?.copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value, style: style),
        ],
      ),
    );
  }
}
