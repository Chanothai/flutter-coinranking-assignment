import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/utils/failure_message.dart';
import 'package:mobile_assignment/core/widgets/empty_view.dart';
import 'package:mobile_assignment/core/widgets/error_retry_view.dart';
import 'package:mobile_assignment/core/widgets/loading_indicator.dart';
import 'package:mobile_assignment/core/widgets/max_content_width.dart';
import 'package:mobile_assignment/features/coin_detail/presentation/view/coin_detail_sheet.dart';
import 'package:mobile_assignment/features/coin_list/presentation/bloc/coin_list_bloc.dart';
import 'package:mobile_assignment/features/coin_list/presentation/composition/compose_list_items.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/coin_row.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/coin_search_field.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/invite_row.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/top_three_section.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// The app's home screen: the paginated coin ranking, and the results of a
/// search over it (tasks 1, 3 and 5).
///
/// The design has no app bar. The search field is a sibling of the list rather
/// than a header inside it, which is what makes it *fixed*: only the list
/// below it scrolls (task 5).
class CoinListPage extends StatelessWidget {
  const CoinListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: MaxContentWidth(
          child: Column(
            children: [
              CoinSearchField(),
              Expanded(child: _CoinListBody()),
            ],
          ),
        ),
      ),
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
            // A search that matched nothing is a success with no coins, and it
            // gets its own state — never the error view (task 5, D3).
            if (state.hasNoSearchResults) {
              return EmptyView(
                message: AppLocalizations.of(context).emptySearchResults,
              );
            }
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
  void didUpdateWidget(covariant _CoinListView oldWidget) {
    super.didUpdateWidget(oldWidget);

    // A different list is on screen now — results instead of the ranking, or
    // the ranking restored after a search — so the old offset points at
    // nothing meaningful. Entering search passes through a full-screen loader,
    // which disposes this widget anyway; clearing does not, because the
    // ranking is restored without a request (D3), so this is the case that
    // needs handling.
    if (oldWidget.state.mode != widget.state.mode ||
        oldWidget.state.query != widget.state.query) {
      _jumpToTop();
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  /// After the frame, because the new list has not been laid out yet and
  /// jumping beyond its extent would be rejected.
  void _jumpToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      if (_controller.offset == 0) return;
      _controller.jumpTo(0);
    });
  }

  /// The user scrolled: ask for more once the end of the extent is close.
  ///
  /// Fires on nearly every scroll frame on purpose — `droppable()` and the
  /// Bloc's own guards decide whether it means anything (gotcha #8), which
  /// keeps the duplicate-fetch logic in one testable place.
  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    if (position.maxScrollExtent - position.pixels > _nextPageThreshold) return;

    _requestNextPage();
  }

  /// The list is not scrollable at all: ask for more anyway.
  ///
  /// Ten rows do not fill a tablet or a landscape phone, and a list that cannot
  /// be dragged can never reach [_onScroll] — infinite scroll would simply stop
  /// at page one on exactly the screens the responsiveness criterion cares
  /// about (gotcha #9). Bounded: the Bloc ignores the event once the viewport
  /// is full or the end of the data is reached, and ignoring it emits no new
  /// state, so there is no rebuild to trigger another round.
  void _fillViewport() {
    if (!mounted || !_controller.hasClients) return;
    if (_controller.position.maxScrollExtent > 0) return;

    _requestNextPage();
  }

  void _requestNextPage() =>
      context.read<CoinListBloc>().add(const CoinListNextPageRequested());

  /// Pull-to-refresh (task 4).
  ///
  /// The returned future is what keeps the indicator spinning, so it completes
  /// when the Bloc says the reload is over — not when the event was posted,
  /// which would retract the spinner before the data arrived.
  Future<void> _onRefresh() async {
    // Search disables the gesture (D3); returning immediately means the
    // indicator cannot spin forever waiting for a state the Bloc will not emit.
    if (widget.state.mode == CoinListMode.search) return;

    final bloc = context.read<CoinListBloc>()..add(const CoinListRefreshed());
    await bloc.stream
        .firstWhere((state) => !state.isRefreshing)
        // The page was disposed mid-refresh and the Bloc closed: nothing left
        // to wait for, and nothing to report.
        .onError<StateError>((_, _) => bloc.state);
  }

  @override
  Widget build(BuildContext context) {
    // The list's shape is decided by a pure function, never assembled here
    // (D2): this widget only asks what the rows are and pattern-matches over
    // the answer. The Top-3 section is deliberately *not* part of it — it is a
    // header above the list, so it cannot shift an invite position.
    final items = composeListItems(widget.state.coins);

    // After layout, because whether the content fits is not knowable until the
    // rows have been measured.
    WidgetsBinding.instance.addPostFrameCallback((_) => _fillViewport());

    return Column(
      children: [
        // Task 6: hidden while searching, because the Bloc empties `topCoins`
        // the moment search mode begins and refills it when the ranking comes
        // back (D3).
        TopThreeSection(
          coins: widget.state.topCoins,
          onCoinTap: (coin) =>
              showCoinDetailSheet(context: context, uuid: coin.uuid),
        ),
        Expanded(child: _buildList(items)),
      ],
    );
  }

  Widget _buildList(List<ListItem> items) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      // Task 5: while searching, pull-to-refresh is *disabled*, not merely
      // ignored. Refusing the scroll notification means the indicator never
      // engages, so the user never sees a spinner promising a reload that will
      // not happen — and it can never fight the results for the list.
      notificationPredicate: (notification) =>
          widget.state.mode == CoinListMode.browse &&
          defaultScrollNotificationPredicate(notification),
      child: ListView.separated(
        controller: _controller,
        // Without it a list shorter than the viewport cannot be dragged, so it
        // could never be refreshed either.
        physics: const AlwaysScrollableScrollPhysics(),
        // One extra slot for the trailer: the bottom loader, a next-page error,
        // or nothing. Kept out of the composed items so a spinner appearing at
        // the bottom cannot shift an invite row (D2).
        itemCount: items.length + 1,
        separatorBuilder: (context, index) => const Divider(
          height: 1,
          thickness: 1,
          indent: CoinRow.dividerIndent,
        ),
        itemBuilder: (context, index) {
          if (index == items.length) return _Trailer(state: widget.state);

          // Exhaustive over the sealed `ListItem`: adding a third kind of row
          // stops this compiling rather than rendering a blank line.
          return switch (items[index]) {
            CoinListItem(:final coin) => CoinRow(
              coin: coin,
              // Task 2: any row opens the detail sheet (D8).
              onTap: () =>
                  showCoinDetailSheet(context: context, uuid: coin.uuid),
            ),
            InviteListItem() => const InviteRow(),
          };
        },
      ),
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
