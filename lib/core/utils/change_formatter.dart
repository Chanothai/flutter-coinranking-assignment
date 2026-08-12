import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';

/// Direction of a 24h price change, chosen by the formatter so that no widget
/// re-implements the comparison (DECISIONS.md D6).
enum ChangeDirection {
  /// `change >= 0` — green pill, upward arrow. Zero counts as up because the
  /// assignment says "red down arrow, otherwise green up arrow".
  up,

  /// `change < 0` — red pill, downward arrow.
  down,

  /// The API sent no change at all — neutral pill, no arrow.
  none,
}

/// Presentation-ready 24h change: the text plus the direction it points.
///
/// Deliberately carries no `Color` or `IconData`: theming stays in the widget
/// layer, this stays a pure function that is trivial to unit-test.
class FormattedChange extends Equatable {
  const FormattedChange({required this.label, required this.direction});

  /// Always signed, always two decimals, e.g. `+0.56%` / `-1.20%`.
  final String label;

  /// Which way the value moved, or [ChangeDirection.none] when unknown.
  final ChangeDirection direction;

  @override
  List<Object?> get props => [label, direction];

  @override
  bool get stringify => true;
}

/// `+1.23` / `-1.23` — the sign is part of the pattern, never string surgery.
///
/// The pattern and the trailing `%` are number formatting, not translatable
/// prose, so they belong to `intl` rather than to the ARB — as do the `$` and
/// the grouping in `price_formatter` and `market_cap_formatter`. The one word
/// in any of them, the market-cap suffix, *is* an ARB message.
final NumberFormat _signedTwoDecimals = NumberFormat(
  '+#,##0.00;-#,##0.00',
  'en_US',
);

/// Formats a 24h change percentage (DECISIONS.md D6).
FormattedChange formatChange(double? value) {
  if (value == null || value.isNaN || value.isInfinite) {
    return const FormattedChange(
      label: kEmDash,
      direction: ChangeDirection.none,
    );
  }
  // Coinranking sends an unmoved coin as the string "-0.00", which parses to
  // IEEE negative zero. `-0.0 < 0` is false, so the badge points up (correct
  // per D6) while `intl` still honours the sign bit and prints "-0.00%" — a
  // green up arrow next to a minus sign. Collapsing the two zeros first keeps
  // the arrow and the label telling the same story. Seen on USDC in the live
  // list, not hypothetical.
  final normalized = value == 0 ? 0.0 : value;

  return FormattedChange(
    label: '${_signedTwoDecimals.format(normalized)}%',
    direction: normalized < 0 ? ChangeDirection.down : ChangeDirection.up,
  );
}
