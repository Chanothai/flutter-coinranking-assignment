import 'package:intl/intl.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';

/// `$63,750.99` — the default price rendering shown in the design.
final NumberFormat _standard = NumberFormat.currency(
  locale: 'en_US',
  symbol: r'$',
  decimalDigits: 2,
);

/// Minimum two, maximum eight decimals: `intl` drops the optional trailing
/// zeros for us, so `0.00000026` keeps its digits while `0.005` stays short.
final NumberFormat _subCent = NumberFormat(r'$#,##0.00######', 'en_US');

/// Threshold below which two decimals would collapse a real price to `$0.00`.
const double _subCentThreshold = 0.01;

/// Formats a coin price (DECISIONS.md D9).
///
/// Two decimals with thousands separators; between zero (exclusive) and one
/// cent, up to eight decimals with trailing zeros trimmed so micro-cap coins
/// show a real value. Null or unparseable prices render as an em dash.
String formatPrice(double? value) {
  if (value == null || value.isNaN || value.isInfinite) return kEmDash;
  if (value > 0 && value < _subCentThreshold) return _subCent.format(value);
  return _standard.format(value);
}
