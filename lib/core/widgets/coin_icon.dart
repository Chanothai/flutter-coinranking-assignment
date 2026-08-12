import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Default edge length of a coin icon in the list, in logical pixels.
const double kCoinIconSize = 40;

/// Renders a Coinranking coin icon, whatever format it happens to be in.
///
/// Coinranking mixes formats within a single page — in the captured fixture
/// BTC, ETH, USDT, USDC and XRP are `.svg` while BNB, SOL, TRX, HYPE and DOGE
/// are `.png` — and `cached_network_image` cannot decode SVG, so branching on
/// the URL is the difference between a full page of icons and half a page of
/// broken images (D5). `iconUrl` may also be null (`project-gotchas` #2).
///
/// The artwork is drawn unclipped: Coinranking icons carry their own shape
/// (circles for BTC and DOGE, rounded squares for SOL and wstETH, diamonds for
/// ETH), exactly as the design shows them.
class CoinIcon extends StatelessWidget {
  const CoinIcon({required this.iconUrl, this.size = kCoinIconSize, super.key});

  /// Absolute icon URL as the API sent it, or null when it sent none.
  final String? iconUrl;

  /// Edge length of the square the icon is drawn into.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(dimension: size, child: _artwork(context));
  }

  Widget _artwork(BuildContext context) {
    final url = iconUrl?.trim();
    if (url == null || url.isEmpty) return _Placeholder(size: size);

    if (_isSvg(url)) {
      return SvgPicture.network(
        url,
        width: size,
        height: size,
        placeholderBuilder: (_) => _Placeholder(size: size),
        errorBuilder: (_, _, _) => _Placeholder(size: size),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      placeholder: (_, _) => _Placeholder(size: size),
      errorWidget: (_, _, _) => _Placeholder(size: size),
    );
  }

  /// Checks the URL *path*, not the whole string: a query parameter containing
  /// `.svg` must not switch the renderer, and a missing extension must fall
  /// through to the raster path rather than crash the SVG parser.
  static bool _isSvg(String url) {
    final path = Uri.tryParse(url)?.path ?? url;
    return path.toLowerCase().endsWith('.svg');
  }
}

/// Neutral stand-in used while an icon loads, when the URL is null, and when
/// the download or decode fails. A missing icon must never break a row.
class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.monetization_on_outlined,
        size: size * 0.6,
        color: colors.onSurfaceVariant,
      ),
    );
  }
}
