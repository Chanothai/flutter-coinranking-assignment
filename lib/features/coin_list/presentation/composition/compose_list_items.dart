import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';
import 'package:mobile_assignment/features/coin_list/presentation/composition/list_item.dart';

export 'package:mobile_assignment/features/coin_list/presentation/composition/list_item.dart';

/// The first row the invite item occupies, 1-based (task 7).
const int kFirstInvitePosition = 5;

/// Turns the coins of the main list into the rows the list actually renders,
/// inserting the "Invite Friends" item at positions 5, 10, 20, 40, 80, 160, …
/// (task 7, D2).
///
/// The progression doubles — it is not "every five rows" — and the positions
/// are **1-based indices into the list this function returns**, so each invite
/// pushes the coins after it down by one and genuinely *is* row 5, row 10, row
/// 20 on screen. Counting coins instead would put the invites on rows 5, 11,
/// 22, 44: positions the assignment never mentions.
///
/// Two things stay outside the count, by construction:
///
/// * the Top-3 section, which is a header above the list rather than a row;
/// * the bottom loader and the end-of-list trailer, which the view appends
///   after these items, so a spinner can never shift an invite row.
///
/// Taking only a `List<Coin>` is what makes this mode-agnostic: search results
/// get their invites from the same code path, which is exactly what task 7
/// asks for, and there is no `mode` flag to get wrong.
///
/// A list shorter than [kFirstInvitePosition] coins renders no invite at all —
/// there is no row 5 to put it on.
List<ListItem> composeListItems(List<Coin> coins) {
  final items = <ListItem>[];
  var nextInvitePosition = kFirstInvitePosition;

  for (final coin in coins) {
    // `items.length + 1` is the 1-based position the next row will occupy. The
    // invite claims it first, and the coin takes the row below.
    if (items.length + 1 == nextInvitePosition) {
      items.add(const InviteListItem());
      nextInvitePosition *= 2;
    }
    items.add(CoinListItem(coin));
  }

  return List<ListItem>.unmodifiable(items);
}
