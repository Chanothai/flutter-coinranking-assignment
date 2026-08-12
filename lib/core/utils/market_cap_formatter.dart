import 'package:intl/intl.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// The magnitude a market cap is rendered in (DECISIONS.md D7).
enum _MarketCapUnit { trillion, billion, million }

/// Suffix thresholds, largest first.
const List<(double, _MarketCapUnit)> _units = [
  (1e12, _MarketCapUnit.trillion),
  (1e9, _MarketCapUnit.billion),
  (1e6, _MarketCapUnit.million),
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
///
/// Takes [AppLocalizations] for the same reason `failureMessage` does: the
/// suffix is a *word on the screen*, so it belongs in the ARB. The amount and
/// the word are one parameterized message rather than a number with an English
/// noun glued onto it, because a locale that puts the unit first — or declines
/// it — cannot be served by concatenation.
String formatMarketCap(AppLocalizations l10n, double? value) {
  if (value == null || value.isNaN || value.isInfinite) return kEmDash;

  final magnitude = value.abs();
  for (var i = 0; i < _units.length; i++) {
    final (factor, unit) = _units[i];
    if (roundToTwoDecimals(magnitude) < factor) continue;

    final scaled = value / factor;
    final promotes = roundToTwoDecimals(scaled.abs()) >= 1000 && i > 0;
    if (promotes) {
      final (largerFactor, largerUnit) = _units[i - 1];
      return _suffixed(l10n, largerUnit, value / largerFactor);
    }
    return _suffixed(l10n, unit, scaled);
  }

  return _currency.format(value);
}

/// Puts the formatted amount inside the localized message for [unit].
String _suffixed(AppLocalizations l10n, _MarketCapUnit unit, double scaled) {
  final amount = _currency.format(scaled);

  return switch (unit) {
    _MarketCapUnit.trillion => l10n.marketCapTrillion(amount),
    _MarketCapUnit.billion => l10n.marketCapBillion(amount),
    _MarketCapUnit.million => l10n.marketCapMillion(amount),
  };
}
