import 'package:intl/intl.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';

/// Suffix thresholds, largest first (DECISIONS.md D7).
const List<(double, String)> _units = [
  (1e12, 'trillion'),
  (1e9, 'billion'),
  (1e6, 'million'),
];

/// `$1,234.56` — used both for the scaled value and the sub-million case, so
/// the grouping and the currency symbol come from `intl` rather than from
/// hand-rolled string work.
final NumberFormat _currency = NumberFormat.currency(
  locale: 'en_US',
  symbol: r'$',
  decimalDigits: 2,
);

/// Formats a market capitalisation as `$1.28 trillion` (D7).
///
/// Two decimals plus a trillion/billion/million suffix; below one million a
/// plain grouped number with no suffix (`$12,345.67`); null or unparseable
/// values render as an em dash.
///
/// Rounding happens **before** the suffix is chosen, so `999.995e9` renders as
/// `$1.00 trillion` and never as `$1000.00 billion`.
String formatMarketCap(double? value) {
  if (value == null || value.isNaN || value.isInfinite) return kEmDash;

  final magnitude = value.abs();
  for (var i = 0; i < _units.length; i++) {
    final (factor, name) = _units[i];
    if (roundToTwoDecimals(magnitude) < factor) continue;

    final scaled = value / factor;
    final promotes = roundToTwoDecimals(scaled.abs()) >= 1000 && i > 0;
    if (promotes) {
      final (largerFactor, largerName) = _units[i - 1];
      return '${_currency.format(value / largerFactor)} $largerName';
    }
    return '${_currency.format(scaled)} $name';
  }

  return _currency.format(value);
}
