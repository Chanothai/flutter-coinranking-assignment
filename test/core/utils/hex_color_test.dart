import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/utils/hex_color.dart';

void main() {
  group('hexToColor', () {
    test('parses a six-digit value with a leading hash', () {
      expect(hexToColor('#f7931A'), const Color(0xFFF7931A));
    });

    test('parses a six-digit value without a leading hash', () {
      expect(hexToColor('f7931A'), const Color(0xFFF7931A));
    });

    test('expands the three-digit shorthand SOL uses in the fixture', () {
      expect(hexToColor('#000'), const Color(0xFF000000));
      expect(hexToColor('#0af'), const Color(0xFF00AAFF));
    });

    test('parses an eight-digit value as ARGB, preserving the alpha', () {
      expect(hexToColor('#80f7931A'), const Color(0x80F7931A));
    });

    test('ignores surrounding whitespace', () {
      expect(hexToColor('  #3C3C3D '), const Color(0xFF3C3C3D));
    });

    test('falls back when the API sends no colour', () {
      expect(hexToColor(null), kFallbackCoinColor);
      expect(hexToColor(''), kFallbackCoinColor);
      expect(hexToColor('#'), kFallbackCoinColor);
    });

    test('falls back on garbage rather than throwing', () {
      expect(hexToColor('not-a-color'), kFallbackCoinColor);
      expect(hexToColor('#gggggg'), kFallbackCoinColor);
      expect(hexToColor('#12345'), kFallbackCoinColor);
    });

    test('accepts a caller-supplied fallback', () {
      expect(
        hexToColor(null, fallback: const Color(0xFF123456)),
        const Color(0xFF123456),
      );
    });
  });
}
