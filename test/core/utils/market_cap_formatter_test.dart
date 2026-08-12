import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/utils/json_parsing.dart';
import 'package:mobile_assignment/core/utils/market_cap_formatter.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';

void main() {
  group('formatMarketCap', () {
    test('renders values of a trillion or more with the trillion suffix', () {
      expect(formatMarketCap(1_000_000_000_000), r'$1.00 trillion');
      expect(formatMarketCap(1279419486422), r'$1.28 trillion');
    });

    test('renders values of a billion or more with the billion suffix', () {
      expect(formatMarketCap(1_000_000_000), r'$1.00 billion');
      expect(formatMarketCap(227778416427), r'$227.78 billion');
    });

    test('renders values of a million or more with the million suffix', () {
      expect(formatMarketCap(1_000_000), r'$1.00 million');
      expect(formatMarketCap(12345678), r'$12.35 million');
    });

    test('renders below a million as a grouped number with no suffix', () {
      expect(formatMarketCap(12345.67), r'$12,345.67');
      expect(formatMarketCap(999999.99), r'$999,999.99');
      expect(formatMarketCap(0), r'$0.00');
    });

    test('keeps 999.994 billion in billions because it rounds down', () {
      expect(formatMarketCap(999_994_000_000), r'$999.99 billion');
    });

    test('promotes 999.995 billion to 1.00 trillion instead of 1000.00 '
        'billion', () {
      expect(formatMarketCap(999_995_000_000), r'$1.00 trillion');
    });

    test('promotes 999.995 million to 1.00 billion for the same reason', () {
      expect(formatMarketCap(999_995_000), r'$1.00 billion');
    });

    test('promotes a sub-million value that rounds up to one million', () {
      expect(formatMarketCap(999999.999), r'$1.00 million');
    });

    test('renders an em dash when the market cap is missing', () {
      expect(formatMarketCap(null), kEmDash);
    });

    test('renders an em dash for a non-numeric API value', () {
      expect(formatMarketCap(toDoubleOrNull('abc')), kEmDash);
    });

    test('keeps the sign for a negative value', () {
      expect(formatMarketCap(-2_500_000_000), r'-$2.50 billion');
    });
  });
}
