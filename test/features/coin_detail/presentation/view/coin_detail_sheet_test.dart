import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/features/coin_detail/domain/entities/coin_detail.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/bloc/coin_detail_bloc.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/view/coin_detail_sheet.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/coin_factory.dart';
import '../../../../helpers/pump_app.dart';

class _MockCoinRepository extends Mock implements CoinRepository {}

/// The two required detail widget tests (`test-quality`, 1 and 2 of 3).
///
/// Both cover a *null field the live API really sends* (`project-gotchas` #2)
/// and both drive the sheet through a real [CoinDetailBloc] over a mocked
/// repository, so the fallback is proven end to end from payload to pixel.
void main() {
  late _MockCoinRepository repository;
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await loadEnglish();
  });

  setUp(() {
    repository = _MockCoinRepository();
  });

  /// Renders the sheet for [detail] and settles the fetch.
  ///
  /// [key] makes each call build a *new* `BlocProvider` element, so a second
  /// pump inside one test really creates a second Bloc instead of silently
  /// reusing the first one's state.
  Future<void> pumpSheet(
    WidgetTester tester,
    CoinDetail detail, {
    required String key,
  }) async {
    when(
      () => repository.getCoinDetail(any()),
    ).thenAnswer((_) async => detail);

    await tester.pumpApp(
      BlocProvider(
        key: ValueKey(key),
        create: (_) =>
            CoinDetailBloc(repository: repository, uuid: detail.coin.uuid)
              ..add(const CoinDetailRequested()),
        child: const CoinDetailSheet(),
      ),
    );
    // First frame is the sheet's spinner; the stubbed answer resolves on the
    // next microtask, so one more pump renders the loaded sheet.
    await tester.pump();
  }

  group('CoinDetailSheet', () {
    testWidgets('shows "No description" when the coin has no description', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        buildCoinDetail(description: null),
        key: 'null-description',
      );

      expect(find.text(l10n.noDescription), findsOneWidget);
    });

    testWidgets('shows "Read more" only when the coin has a usable website', (
      tester,
    ) async {
      // Positive case first — the factory's default coin carries
      // `https://bitcoin.org`. Without this assertion the absence checks below
      // would also pass on a sheet that never renders the link at all.
      await pumpSheet(tester, buildCoinDetail(), key: 'with-website');
      expect(find.text(l10n.readMore), findsOneWidget);

      // The field the API omits for most small coins.
      await pumpSheet(
        tester,
        buildCoinDetail(websiteUrl: null),
        key: 'no-website',
      );
      expect(find.text(l10n.readMore), findsNothing);

      // A website that exists but is not a web page: the link is not rendered,
      // so nothing unvalidated can ever reach `url_launcher`
      // (`security-baseline` M4).
      await pumpSheet(
        tester,
        buildCoinDetail(websiteUrl: 'javascript:alert(1)'),
        key: 'unlaunchable-website',
      );
      expect(find.text(l10n.readMore), findsNothing);
    });
  });
}
