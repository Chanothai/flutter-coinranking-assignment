import 'package:mobile_assignment/features/coin_list/domain/entities/coin.dart';

/// How many coins the Top-3 section shows (task 6).
const int kTopCoinCount = 3;

/// Divides the ranking's first page into the Top-3 section and the coins that
/// start the main list (D1).
///
/// Task 6 lifts ranks 1–3 out of the list while task 1 fetches ten coins per
/// request, so page 1 contributes three coins to the section and seven to the
/// list. That is a deliberate choice, not an accident: one request per page
/// keeps one loading state, one failure state, and an end-of-data test that
/// reads the raw response length — `state.coins.length` cannot be used, because
/// page 1 consumed ten coins while contributing seven.
///
/// Only ever applied to the *first* page in browse mode. Later pages append
/// whole, and search results are never split (D3): there is no ranking to take
/// a top three from.
///
/// A page shorter than [kTopCoinCount] degrades to a shorter section and an
/// empty list rather than throwing — no coin is invented and none is lost.
({List<Coin> top, List<Coin> rest}) splitTopCoins(List<Coin> firstPage) {
  if (firstPage.length <= kTopCoinCount) {
    return (top: List<Coin>.unmodifiable(firstPage), rest: const []);
  }

  return (
    top: List<Coin>.unmodifiable(firstPage.take(kTopCoinCount)),
    rest: List<Coin>.unmodifiable(firstPage.skip(kTopCoinCount)),
  );
}
