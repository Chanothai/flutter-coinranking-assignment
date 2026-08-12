import 'package:flutter/material.dart';
import 'package:mobile_assignment/app/theme.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// Root widget and composition root of the application.
///
/// Repository and Bloc providers are added here as feature slices land; no
/// service locator is used.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildAppTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _PlaceholderPage(),
    );
  }
}

/// Temporary home screen, replaced by the coin list in slice 3.
class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coinListTitle)),
      body: Center(child: Text(l10n.placeholderMessage)),
    );
  }
}
