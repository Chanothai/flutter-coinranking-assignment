import 'package:equatable/equatable.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// One rendered row of the main list.
///
/// Sealed so the view has to handle every kind: a `switch` over a [ListItem]
/// that forgets one stops compiling rather than silently rendering nothing.
sealed class ListItem extends Equatable {
  const ListItem();

  @override
  bool get stringify => true;
}

/// A coin row.
final class CoinListItem extends ListItem {
  const CoinListItem(this.coin);

  final Coin coin;

  @override
  List<Object?> get props => [coin];
}

/// The "Invite Friends" row injected at the positions task 7 names (D2).
///
/// Carries no data: every invite row is the same row, which is also what makes
/// `const InviteListItem()` usable as an expectation in the composition tests.
final class InviteListItem extends ListItem {
  const InviteListItem();

  @override
  List<Object?> get props => const [];
}
