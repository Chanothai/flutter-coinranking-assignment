import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/utils/change_formatter.dart';
import 'package:mobile_assignment/core/utils/json_parsing.dart';
import 'package:mobile_assignment/core/utils/number_display.dart';

void main() {
  group('formatChange', () {
    test('marks a negative change as down and keeps the minus sign', () {
      expect(
        formatChange(-0.46),
        const FormattedChange(label: '-0.46%', direction: ChangeDirection.down),
      );
    });

    test('marks a positive change as up and adds an explicit plus sign', () {
      expect(
        formatChange(0.56),
        const FormattedChange(label: '+0.56%', direction: ChangeDirection.up),
      );
    });

    test('treats zero as up, per the spec wording "otherwise green up"', () {
      expect(
        formatChange(0),
        const FormattedChange(label: '+0.00%', direction: ChangeDirection.up),
      );
    });

    test('reads negative zero as flat, so the arrow and the sign agree', () {
      // Coinranking sends an unmoved coin as the string "-0.00"; parsed, that
      // is IEEE -0.0, which is not less than zero. Without normalisation the
      // badge pointed up in green while reading "-0.00%" — observed on USDC in
      // the live list.
      expect(
        formatChange(double.parse('-0.00')),
        const FormattedChange(label: '+0.00%', direction: ChangeDirection.up),
      );
    });

    test('always shows exactly two decimals, padding and rounding', () {
      expect(formatChange(11.1).label, '+11.10%');
      expect(formatChange(-2.016).label, '-2.02%');
      expect(formatChange(0.456).label, '+0.46%');
      expect(formatChange(1234.5).label, '+1,234.50%');
    });

    test('renders an em dash with no direction when change is missing', () {
      expect(
        formatChange(null),
        const FormattedChange(label: kEmDash, direction: ChangeDirection.none),
      );
    });

    test('renders an em dash for a non-numeric API value', () {
      expect(
        formatChange(toDoubleOrNull('n/a')).direction,
        ChangeDirection.none,
      );
    });
  });
}
