/// Defensive JSON coercion shared by every DTO.
///
/// Coinranking sends all numerics as strings (`"63750.98"`), sends `null` for
/// `change`, `color`, `description`, `websiteUrl` and sometimes `iconUrl`, and
/// occasionally sends a non-numeric placeholder where a number belongs
/// (`project-gotchas` #2). Parsing must degrade to `null`, never throw: one odd
/// coin may not take down a whole page.
library;

/// Coerces a JSON value to a [double], or null when it is not a usable number.
///
/// Handles `num`, numeric `String` (including exponent form such as
/// `"2.63e-7"`), null, and garbage like `"n/a"`.
double? toDoubleOrNull(Object? value) {
  if (value is num) {
    final asDouble = value.toDouble();
    return asDouble.isFinite ? asDouble : null;
  }
  if (value is String) {
    final parsed = double.tryParse(value.trim());
    return (parsed != null && parsed.isFinite) ? parsed : null;
  }
  return null;
}

/// Coerces a JSON value to an [int], tolerating string-typed integers.
int? toIntOrNull(Object? value) {
  if (value is int) return value;
  if (value is num) return value.isFinite ? value.toInt() : null;
  if (value is String) {
    return int.tryParse(value.trim()) ?? toDoubleOrNull(value)?.toInt();
  }
  return null;
}

/// Returns the value when it is a non-empty [String], otherwise null.
///
/// Empty strings are treated as absent so the UI's "No description" fallback
/// also covers `""`.
String? toStringOrNull(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}
