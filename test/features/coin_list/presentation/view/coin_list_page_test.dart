import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/widgets/error_retry_view.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/domain/repositories/coin_repository.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mobile_assignment/features/coin_list/presentation/view/coin_list_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/coin_factory.dart';
import '../../../../helpers/pump_app.dart';

class _MockCoinRepository extends Mock implements CoinRepository {}

/// A Bloc that remembers what it was asked to do.
///
/// The point of the test below is that the *event* arrives, not merely that
/// the widget rebuilt or that a request happened to go out, so the assertion
/// is made against the events the Bloc actually received.
class _RecordingCoinListBloc extends CoinListBloc {
  _RecordingCoinListBloc({required super.repository});

  final List<CoinListEvent> receivedEvents = <CoinListEvent>[];

  @override
  void onEvent(CoinListEvent event) {
    receivedEvents.add(event);
    super.onEvent(event);
  }
}

void main() {
  late _MockCoinRepository repository;

  setUp(() {
    repository = _MockCoinRepository();
  });

  group('CoinListPage error state', () {
    // Required widget test 3 of 3 (`test-quality`): the retry button is the
    // whole of task 3's "reload the failed request", and it is the one piece
    // of that requirement that cannot be checked in a Bloc test — the button
    // has to be wired to the Bloc for it to work.
    testWidgets(
      'sends CoinListRetried to the Bloc and reloads the failed request when '
      'Try again is tapped',
      (tester) async {
        // A short page, so nothing chases a second page while the test runs.
        final coins = <Coin>[buildCoin()];
        var attempt = 0;
        when(
          () => repository.getCoins(
            offset: any(named: 'offset'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async {
          attempt++;
          if (attempt == 1) throw const NetworkFailure();
          return buildPage(coins);
        });

        late final _RecordingCoinListBloc bloc;
        await tester.pumpApp(
          BlocProvider<CoinListBloc>(
            // The provider owns the Bloc's lifecycle, as it does in the app.
            // Closing it by hand from a tear-down would deadlock: `close()`
            // completes on a microtask, and inside a widget test microtasks
            // only run while frames are being pumped.
            create: (_) =>
                bloc = _RecordingCoinListBloc(repository: repository)
                  ..add(const CoinListStarted()),
            child: const CoinListPage(),
          ),
        );
        // One frame renders the loader; the stubbed failure lands on the next
        // microtask, so a second pump renders the error state.
        await tester.pump();

        final l10n = await loadEnglish();
        expect(
          find.byType(ErrorRetryView),
          findsOneWidget,
          reason: 'the first page failed, so the error state must be showing',
        );
        expect(find.text(l10n.errorNoConnection), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, l10n.retry));
        // Frame one dispatches and shows the loader, frame two the reloaded
        // list.
        await tester.pump();
        await tester.pump();

        expect(bloc.receivedEvents, contains(const CoinListRetried()));
        verify(() => repository.getCoins(offset: 0)).called(2);
        // And the recovery is real: the error is gone and the coin is on
        // screen, which is what "reloads the failed request" means to a user.
        expect(find.byType(ErrorRetryView), findsNothing);
        expect(find.text('BTC'), findsOneWidget);
      },
    );
  });
}
