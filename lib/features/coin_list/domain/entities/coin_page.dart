import 'package:equatable/equatable.dart';
import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// One page of coins, plus how many entries the API actually sent.
///
/// The two are not always the same number, which is the whole reason this type
/// exists: an entry that is not a coin object at all is dropped while parsing
/// so that one piece of junk cannot fail a whole page (`project-gotchas` #2).
/// The end of the data is a short page (D1), and that judgement has to be made
/// on [receivedCount] — a page of ten with one unusable entry would otherwise
/// look like the end of the ranking and stop pagination for good, with no
/// error and no spinner to show for it.
class CoinPage extends Equatable {
  const CoinPage({required this.coins, required this.receivedCount});

  /// The coins that could be read, in the order the API returned them.
  final List<Coin> coins;

  /// How many entries the response carried, parsable or not.
  final int receivedCount;

  @override
  List<Object?> get props => [coins, receivedCount];
}
