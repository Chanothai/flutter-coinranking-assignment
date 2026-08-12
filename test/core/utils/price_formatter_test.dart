import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/utils/json_parsing.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';
import 'package:mobile_assignment/core/utils/price_formatter.dart';

void main() {
  group('formatPrice', () {
    test('renders a normal price with two decimals and separators', () {
      expect(formatPrice(63750.985607528186), r'$63,750.99');
      expect(formatPrice(1.6423831219276188), r'$1.64');
    });

    test('renders exactly one cent with two decimals', () {
      expect(formatPrice(0.01), r'$0.01');
    });

    test('expands a sub-cent price instead of collapsing it to zero', () {
      // BTT in coins_search.json: "2.63134453917e-7".
      expect(formatPrice(2.63134453917e-7), r'$0.00000026');
    });

    test('trims trailing zeros on a sub-cent price', () {
      expect(formatPrice(0.005), r'$0.005');
      expect(formatPrice(0.0012), r'$0.0012');
    });

    test('renders zero with two decimals', () {
      expect(formatPrice(0), r'$0.00');
    });

    test('renders an em dash when the price is missing', () {
      expect(formatPrice(null), kEmDash);
    });

    test('renders an em dash for a non-numeric API value', () {
      expect(formatPrice(toDoubleOrNull('n/a')), kEmDash);
    });
  });
}
