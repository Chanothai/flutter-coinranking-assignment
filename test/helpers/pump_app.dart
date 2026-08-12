import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/app/theme.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// Pumps [widget] inside the same shell the app uses.
///
/// The localization delegates are the point: every string under test is looked
/// up through `AppLocalizations.of(context)`, so a widget pumped in a bare
/// `MaterialApp` would throw instead of rendering (`test-quality` rule 6). The
/// real theme comes along so colours and text styles are the shipped ones.
extension PumpApp on WidgetTester {
  Future<void> pumpApp(Widget widget) {
    return pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: widget),
      ),
    );
  }
}

/// The English messages, for assertions that must not hardcode UI copy.
Future<AppLocalizations> loadEnglish() =>
    AppLocalizations.delegate.load(const Locale('en'));
