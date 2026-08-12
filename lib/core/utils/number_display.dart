/// Placeholder rendered wherever the API gave us no usable number
/// (`project-gotchas` #2: every numeric field can be null or non-numeric).
///
/// A typographic symbol rather than prose, so it is a constant and not an ARB
/// message: there is nothing here for a translator to decide.
const String kEmDash = '—';

/// Rounds to two decimals the way the display will.
///
/// Goes through [double.toStringAsFixed] rather than `(v * 100).round() / 100`
/// because market caps reach 1e12 and multiplying them by 100 before rounding
/// flirts with integer range and floating point noise.
double roundToTwoDecimals(double value) =>
    double.parse(value.toStringAsFixed(2));
