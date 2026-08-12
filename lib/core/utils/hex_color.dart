import 'dart:ui';

/// Colour used whenever the API gives no usable `color`.
///
/// Neutral grey rather than a brand colour: it reads as "unknown" on both the
/// list row and the detail sheet. `color` is null for real coins in
/// `coins_search.json` (`project-gotchas` #2), so this path is not theoretical.
const Color kFallbackCoinColor = Color(0xFF9E9E9E);

/// Parses a Coinranking `color` string into a [Color].
///
/// Accepts `#f7931A`, `f7931A`, the three-digit shorthand `#000` (SOL uses it
/// in the captured fixture), and eight-digit `#AARRGGBB`. Null, empty, or
/// malformed input returns [kFallbackCoinColor] instead of throwing — a bad
/// colour must never break a list row.
Color hexToColor(String? hex, {Color fallback = kFallbackCoinColor}) {
  final cleaned = hex?.trim().replaceFirst('#', '');
  if (cleaned == null || cleaned.isEmpty) return fallback;

  final String argb;
  switch (cleaned.length) {
    case 3:
      final r = cleaned[0];
      final g = cleaned[1];
      final b = cleaned[2];
      argb = 'ff$r$r$g$g$b$b';
    case 6:
      argb = 'ff$cleaned';
    case 8:
      argb = cleaned;
    default:
      return fallback;
  }

  final value = int.tryParse(argb, radix: 16);
  return value == null ? fallback : Color(value);
}
