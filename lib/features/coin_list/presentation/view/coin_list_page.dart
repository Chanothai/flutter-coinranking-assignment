import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/utils/failure_message.dart';
import 'package:mobile_assignment/core/widgets/error_retry_view.dart';
import 'package:mobile_assignment/core/widgets/loading_indicator.dart';
import 'package:mobile_assignment/core/widgets/max_content_width.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/coin_row.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// The app's home screen: the paginated coin ranking (tasks 1 and 3).
///
/// The design has no app bar — the list starts under the status bar and slice 5
/// adds the fixed search field above it.
class CoinListPage extends StatelessWidget {
  const CoinListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: MaxContentWidth(child: _CoinListBody())),
    );
  }
}

class _CoinListBody extends StatelessWidget {
  const _CoinListBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoinListBloc, CoinListState>(
      builder: (context, state) {
        switch (state.status) {
          case CoinListStatus.initial:
          case CoinListStatus.loading:
            return const LoadingIndicator();
          case CoinListStatus.failure:
            return Center(
              child: ErrorRetryView(
                message: failureMessage(
                  AppLocalizations.of(context),
                  state.failure ?? const UnknownFailure(),
                ),
                onRetry: () =>
                    context.read<CoinListBloc>().add(const CoinListRetried()),
              ),
            );
          case CoinListStatus.success:
            return _CoinListView(state: state);
        }
      },
    );
  }
}

/// The scrolling list plus its bottom-of-list trailer.
///
/// Stateful only because infinite scroll needs a [ScrollController]; the
/// listener does no arithmetic beyond "am I near the bottom" and never decides
/// whether a fetch is allowed — that judgement belongs to the Bloc.
class _CoinListView extends StatefulWidget {
  const _CoinListView({required this.state});

  final CoinListState state;

  @override
  State<_CoinListView> createState() => _CoinListViewState();
}

class _CoinListViewState extends State<_CoinListView> {
  /// How close to the end of the scroll extent counts as "near the bottom", in
  /// logical pixels — roughly three rows, so the next page is usually already
  /// there when the user arrives.
  static const double _nextPageThreshold = 240;

  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    if (position.maxScrollExtent - position.pixels > _nextPageThreshold) return;

    // Fires on nearly every scroll frame on purpose: `droppable()` and the
    // Bloc's own guards decide whether it means anything (gotcha #8), which
    // keeps the duplicate-fetch logic in one testable place.
    context.read<CoinListBloc>().add(const CoinListNextPageRequested());
  }

  @override
  Widget build(BuildContext context) {
    final coins = widget.state.coins;

    return ListView.separated(
      controller: _controller,
      // One extra slot for the trailer: the bottom loader, a next-page error,
      // or nothing. Kept out of the item list so slice 6's invite positions
      // cannot be shifted by a spinner.
      itemCount: coins.length + 1,
      separatorBuilder: (context, index) => const Divider(
        height: 1,
        thickness: 1,
        indent: CoinRow.dividerIndent,
      ),
      itemBuilder: (context, index) {
        if (index == coins.length) return _Trailer(state: widget.state);
        return CoinRow(coin: coins[index]);
      },
    );
  }
}

/// What sits under the last coin: a spinner while the next page loads, an
/// error with its own retry when that page failed, and nothing otherwise.
class _Trailer extends StatelessWidget {
  const _Trailer({required this.state});

  final CoinListState state;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) return const BottomLoadingIndicator();

    final failure = state.nextPageFailure;
    if (failure != null) {
      return ErrorRetryView(
        message: failureMessage(AppLocalizations.of(context), failure),
        onRetry: () =>
            context.read<CoinListBloc>().add(const CoinListNextPageRequested()),
      );
    }

    return const SizedBox.shrink();
  }
}
