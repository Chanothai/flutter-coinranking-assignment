import 'package:equatable/equatable.dart';

/// Everything the user can do to the coin list.
///
/// The vocabulary maps one-to-one onto the assignment's user actions (D13), and
/// each event gets its own concurrency strategy in the Bloc constructor.
/// Slices 4 and 5 extend this set with refresh, search and clear.
sealed class CoinListEvent extends Equatable {
  const CoinListEvent();

  @override
  List<Object?> get props => const [];
}

/// The screen was opened: load the first page.
final class CoinListStarted extends CoinListEvent {
  const CoinListStarted();
}

/// The user pulled the list down: reload every coin from page 1 (task 4).
///
/// A genuine reload, not an append — the loaded pages are replaced by a fresh
/// first page. Ignored while the list is in search mode (D3); slice 5 also
/// stops the gesture from being offered at all.
final class CoinListRefreshed extends CoinListEvent {
  const CoinListRefreshed();
}

/// The list was scrolled near its bottom: load the page after the current one.
///
/// A scroll listener fires this continuously, so the Bloc applies
/// `droppable()` and additionally refuses to fetch once the end is reached
/// (`project-gotchas` #8).
final class CoinListNextPageRequested extends CoinListEvent {
  const CoinListNextPageRequested();
}

/// "Try again" was tapped on the full-screen error: replay the request that
/// failed, which in browse mode is the first page.
final class CoinListRetried extends CoinListEvent {
  const CoinListRetried();
}
