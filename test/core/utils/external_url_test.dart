import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/utils/external_url.dart';

void main() {
  group('parseExternalUrl', () {
    test('accepts the https website Coinranking sends for Bitcoin', () {
      expect(
        parseExternalUrl('https://bitcoin.org'),
        Uri.parse('https://bitcoin.org'),
      );
    });

    test('accepts a plain http URL with a path and a query', () {
      expect(
        parseExternalUrl('http://example.com/coins?ref=app'),
        Uri.parse('http://example.com/coins?ref=app'),
      );
    });

    test('accepts a scheme in any casing', () {
      expect(parseExternalUrl('HTTPS://Bitcoin.org')?.host, 'bitcoin.org');
    });

    test('trims surrounding whitespace before parsing', () {
      expect(
        parseExternalUrl('  https://bitcoin.org  '),
        Uri.parse('https://bitcoin.org'),
      );
    });

    test('rejects null, which is what the API sends for most small coins', () {
      expect(parseExternalUrl(null), isNull);
    });

    test('rejects an empty and a whitespace-only website', () {
      expect(parseExternalUrl(''), isNull);
      expect(parseExternalUrl('   '), isNull);
    });

    test('rejects a javascript: payload', () {
      expect(parseExternalUrl('javascript:alert(1)'), isNull);
    });

    test(
      'rejects a file: path so the OS cannot be asked for local storage',
      () {
        expect(parseExternalUrl('file:///etc/passwd'), isNull);
      },
    );

    test('rejects non-web schemes such as tel: and a custom app link', () {
      expect(parseExternalUrl('tel:+66123456789'), isNull);
      expect(parseExternalUrl('myapp://open?token=secret'), isNull);
    });

    test('rejects a URL with no scheme', () {
      expect(parseExternalUrl('bitcoin.org'), isNull);
    });

    test('rejects a scheme with no host', () {
      expect(parseExternalUrl('https://'), isNull);
      expect(parseExternalUrl('https:///path'), isNull);
    });

    test('rejects a string Uri cannot parse at all', () {
      expect(parseExternalUrl('http://:::not a url'), isNull);
    });
  });
}
