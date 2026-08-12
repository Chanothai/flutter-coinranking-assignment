import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/app/app.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

void main() {
  group('App', () {
    // A smoke test of the composition root, not a UI test: it proves that the
    // hand-wired graph (Dio → data source → repository → Bloc → page) resolves
    // and that the first page is requested on start.
    //
    // `flutter test` runs without `--dart-define`, so the auth interceptor
    // rejects the request locally as a `ClientFailure` (D12). No socket is ever
    // opened, which is what makes this deterministic.
    testWidgets('boots the coin list and reports the missing API key', (
      tester,
    ) async {
      await tester.pumpWidget(const App());

      // First frame: the Bloc has emitted `loading` and nothing else yet.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // The rejection travels through Dio's interceptor chain over a handful of
      // microtask hops; pumping a few frames is enough and, unlike
      // `pumpAndSettle`, does not deadlock on the spinner's endless animation.
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 10));
      }

      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(l10n.errorApiKey), findsOneWidget);
      expect(find.text(l10n.retry), findsOneWidget);
    });
  });
}
