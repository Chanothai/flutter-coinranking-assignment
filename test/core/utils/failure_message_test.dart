import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/utils/failure_message.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('failureMessage', () {
    test('names the missing API key so a reviewer can fix it themselves', () {
      expect(failureMessage(l10n, const ClientFailure()), l10n.errorApiKey);
      expect(
        failureMessage(l10n, const ClientFailure()),
        contains('COINRANKING_API_KEY'),
      );
    });

    test('tells the user to wait when the free tier throttles the app', () {
      expect(
        failureMessage(l10n, const RateLimitFailure()),
        l10n.errorRateLimited,
      );
    });

    test('blames the connection when the request never reached the API', () {
      expect(
        failureMessage(l10n, const NetworkFailure()),
        l10n.errorNoConnection,
      );
    });

    test('blames Coinranking when the API answered with an error', () {
      expect(failureMessage(l10n, const ServerFailure()), l10n.errorServer);
    });

    test('reports an unexpected payload when parsing fails', () {
      expect(
        failureMessage(l10n, const ParsingFailure()),
        l10n.errorUnexpectedResponse,
      );
    });

    test('falls back to the generic wording of the design for the '
        'unattributable case', () {
      expect(failureMessage(l10n, const UnknownFailure()), l10n.errorGeneric);
      // The design's exact wording (`03-3.png`), not developer-ese.
      expect(l10n.errorGeneric, 'Something went wrong');
    });

    test('resolves every failure in the taxonomy to a non-empty message', () {
      const failures = <Failure>[
        NetworkFailure(),
        RateLimitFailure(),
        ServerFailure(),
        ClientFailure(),
        ParsingFailure(),
        UnknownFailure(),
      ];

      final messages = failures.map((f) => failureMessage(l10n, f)).toList();

      expect(messages.every((message) => message.isNotEmpty), isTrue);
      // Distinct wording is the point of the taxonomy (D4): a throttled key and
      // a dead network must not read the same.
      expect(messages.toSet(), hasLength(failures.length));
    });
  });
}
