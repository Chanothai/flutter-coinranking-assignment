import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/utils/json_parsing.dart';

void main() {
  group('toDoubleOrNull', () {
    test('parses the string-typed numbers the API actually sends', () {
      expect(toDoubleOrNull('63750.985607528186'), 63750.985607528186);
      expect(toDoubleOrNull('-0.46'), -0.46);
      expect(toDoubleOrNull('2.63134453917e-7'), 2.63134453917e-7);
    });

    test('accepts real JSON numbers too', () {
      expect(toDoubleOrNull(42), 42.0);
      expect(toDoubleOrNull(4.2), 4.2);
    });

    test('returns null for a missing value', () {
      expect(toDoubleOrNull(null), isNull);
    });

    test('returns null for non-numeric text instead of throwing', () {
      expect(toDoubleOrNull('n/a'), isNull);
      expect(toDoubleOrNull('abc'), isNull);
      expect(toDoubleOrNull(''), isNull);
    });

    test('returns null for values that are not scalars', () {
      expect(toDoubleOrNull(<String>['1']), isNull);
      expect(toDoubleOrNull(<String, dynamic>{'a': 1}), isNull);
      expect(toDoubleOrNull(true), isNull);
    });

    test('rejects infinity and NaN so formatters never see them', () {
      expect(toDoubleOrNull('Infinity'), isNull);
      expect(toDoubleOrNull('NaN'), isNull);
      expect(toDoubleOrNull(double.infinity), isNull);
    });
  });

  group('toIntOrNull', () {
    test('parses integers and string-typed integers', () {
      expect(toIntOrNull(1), 1);
      expect(toIntOrNull('7'), 7);
    });

    test('truncates a string-typed decimal rank', () {
      expect(toIntOrNull('7.9'), 7);
    });

    test('returns null for missing or non-numeric values', () {
      expect(toIntOrNull(null), isNull);
      expect(toIntOrNull('n/a'), isNull);
    });
  });

  group('toStringOrNull', () {
    test('returns trimmed text', () {
      expect(toStringOrNull('  Bitcoin '), 'Bitcoin');
    });

    test('treats null and blank text as absent', () {
      expect(toStringOrNull(null), isNull);
      expect(toStringOrNull(''), isNull);
      expect(toStringOrNull('   '), isNull);
    });

    test('returns null for a non-string value', () {
      expect(toStringOrNull(42), isNull);
    });
  });
}
