import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/app/app.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

void main() {
  group('App', () {
    testWidgets('renders the localized placeholder home screen', (
      tester,
    ) async {
      await tester.pumpWidget(const App());

      final l10n = await AppLocalizations.delegate.load(const Locale('en'));

      expect(find.text(l10n.coinListTitle), findsOneWidget);
      expect(find.text(l10n.placeholderMessage), findsOneWidget);
    });
  });
}
