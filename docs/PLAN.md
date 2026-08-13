# Build Plan — Coinranking Assignment

Approved 2026-08-12 before implementation began. Slices ship in this order. Every decision
referenced as `Dn` is defined in [DECISIONS.md](DECISIONS.md) and is law.

Work is sequenced as vertical slices so that each one is independently shippable and testable:
a slice is not done until its behaviour is covered by tests, its loading, error and empty
states are handled, and its strings are localized. Requirements are never traded away against
tests for code that ships.

---

## Requirement checklist

### Explicit (from `docs/ASSIGNMENT.md`)

| # | Requirement | Slice |
|---|---|---|
| 1 | 10 coins per request; row shows icon, symbol, marketCap (2dp + suffix), price, change (2dp, red down / green up) | 3 |
| 1 | Infinite scroll, no "Load more" button | 3 |
| 2 | Detail shows icon, name, color, symbol, price, marketCap, description, websiteUrl | 4 |
| 2 | "Read more" only when a website exists; "No description" when description is missing | 4 |
| 3 | Full-screen loader; bottom loader on next page; error UI with a retry that reloads the failed request | 3 |
| 4 | Pull to refresh reloads all coin data | 4 |
| 5 | Fixed search bar; search by name or symbol; 1s debounce; empty state; clear resets; refresh disabled while searching; pagination in results | 5 |
| 6 | Top-3 section above the list, excluded from it, hidden while searching | 6 |
| 7 | Invite item at positions 5, 10, 20, 40, 80, 160…; share sheet with `https://www.7solutions.co.th/jobs`; also in search results | 6 |
| 8 | English localization | 1 + 7 |

### Implicit (evaluation criteria + `project-gotchas`)

- Latest Flutter stable (3.44.5 verified), Dart primary language.
- **Responsive**: content width constrained on tablets, portrait and landscape, no overflow at
  text scale 1.3.
- Clean layered architecture, Bloc state management, zero analyzer issues, formatted (CI runs
  `dart format --set-exit-if-changed`).
- Every API field parsed defensively — all numerics arrive as strings, most fields nullable.
- API key only via `--dart-define`; never committed.
- Rate limiting (HTTP 429) surfaced as a retryable failure.

---

## Architecture

Diagrams (layers, data flow, Bloc boundaries, composition pipeline): [ARCHITECTURE.md](ARCHITECTURE.md).
Slice-by-slice status as it lands: [PROGRESS.md](PROGRESS.md).

```
lib/
├── app/            app.dart · bloc_observer.dart
├── core/
│   ├── network/    dio_client.dart · auth_interceptor.dart · failure.dart · failure_mapper.dart
│   ├── utils/      market_cap_formatter.dart · price_formatter.dart · change_formatter.dart · hex_color.dart
│   └── widgets/    coin_icon.dart · error_retry_view.dart · loading_indicator.dart · empty_view.dart
├── l10n/           app_en.arb            (l10n.yaml at repo root)
└── features/
    ├── coin_list/
    │   ├── domain/       entities/coin.dart · repositories/coin_repository.dart
    │   ├── data/         dtos/coin_dto.dart · data_sources/coin_remote_data_source.dart
    │   │                 repositories/coin_repository_impl.dart
    │   └── presentation/ bloc/{coin_list_bloc,coin_list_event,coin_list_state}.dart
    │                     composition/{list_item.dart,compose_list_items.dart,split_top_coins.dart}
    │                     view/coin_list_page.dart
    │                     widgets/{coin_row,change_badge,top_three_section,invite_row,search_field}.dart
    └── coin_detail/
        ├── domain/       entities/coin_detail.dart          (repository interface shared with coin_list)
        ├── data/         dtos/coin_detail_dto.dart
        └── presentation/ bloc/… · view/coin_detail_sheet.dart
```

**Dependency rule:** `presentation → domain ← data`. Widgets never import `data/` or `dio`;
Blocs depend on the abstract repository only. Composition root is `app.dart`
(`RepositoryProvider` + `BlocProvider`, constructor injection, no service locator).

### Contracts

```dart
// ---- domain -------------------------------------------------------------
class Coin extends Equatable {
  final String uuid, symbol, name;
  final String? iconUrl, color;
  final double? price, marketCap, change;
  final int? rank;
}

class CoinDetail extends Equatable {
  final Coin coin;
  final String? description, websiteUrl;
}

abstract class CoinRepository {
  /// Throws a [Failure]. [search] switches the endpoint to `?search=`.
  Future<List<Coin>> getCoins({required int offset, int limit = 10, String? search});
  Future<CoinDetail> getCoinDetail(String uuid);
}

// ---- failures (D4) ------------------------------------------------------
sealed class Failure implements Exception {}
final class NetworkFailure   extends Failure {}
final class RateLimitFailure extends Failure {}   // HTTP 429
final class ServerFailure    extends Failure {}
final class ClientFailure    extends Failure {}
final class ParsingFailure   extends Failure {}
final class UnknownFailure   extends Failure {}

// ---- coin_list bloc (D3) ------------------------------------------------
enum CoinListStatus { initial, loading, success, failure }
enum CoinListMode { browse, search }

sealed class CoinListEvent {}
final class CoinListStarted           extends CoinListEvent {}
final class CoinListRefreshed         extends CoinListEvent {}   // browse only
final class CoinListNextPageRequested extends CoinListEvent {}
final class CoinListRetried           extends CoinListEvent {}
final class CoinListSearchQueryChanged extends CoinListEvent { final String query; }
final class CoinListSearchCleared     extends CoinListEvent {}

class CoinListState extends Equatable {
  final CoinListStatus status;
  final CoinListMode mode;
  final String query;
  final List<Coin> topCoins;   // ranks 1–3, browse mode only (D1)
  final List<Coin> coins;      // main-list coins, top-3 excluded in browse
  final bool hasReachedEnd, isLoadingMore;
  final Failure? failure;      // full-screen error
  final Failure? nextPageFailure;  // bottom-of-list error
}

// ---- composition (D1, D2) ----------------------------------------------
sealed class ListItem {}
final class CoinListItem extends ListItem { final Coin coin; }
final class InviteListItem extends ListItem {}

List<ListItem> composeListItems(List<Coin> coins);               // pure
({List<Coin> top, List<Coin> rest}) splitTopCoins(List<Coin> firstPage);  // pure
```

**Event transformers.** `CoinListSearchQueryChanged` → 1s debounce (`stream_transform`'s
`.debounce`) piped into `bloc_concurrency`'s `restartable()`. `CoinListNextPageRequested` →
`droppable()`. `CoinListRefreshed`/`CoinListRetried`/`CoinListStarted` → `restartable()`.
Never a `Timer` or `Future.delayed` in a widget.

**Offset math.** `offset = coins.length + (mode == browse ? topCoins.length : 0)`.
`hasReachedEnd` is set from the raw response length (`< limit`), never from `coins.length` (D1).

**Stale-response guard.** The next-page handler captures `(mode, query)` before awaiting and
returns without emitting if either changed (D3).

---

## Slices

Each slice is done only when: `flutter analyze` = 0 · its tests are green · loading/error/empty
states handled · every user-visible string is in `app_en.arb` · DECISIONS.md updated if a new
ambiguity surfaced · 1–3 conventional commits with tests alongside the code.

### Slice 1 — Scaffold
`flutter create . --project-name mobile_assignment --platforms=android,ios`. Dependencies:
`flutter_bloc`, `bloc_concurrency`, `stream_transform`, `dio`, `equatable`, `intl`,
`flutter_svg`, `cached_network_image`, `share_plus`, `url_launcher`; dev: `bloc_test`,
`mocktail`, `very_good_analysis`. Wire `l10n.yaml` + `app_en.arb` and the analysis options.
`.gitignore` covers `.env*`, `*.keystore`, `key.properties`. Remove the stray nested
`test/fixtures/coinranking/fixtures/` duplicate directory.
**Done:** analyze 0, `flutter test` green, `dart format` clean, app boots to a placeholder.

### Slice 2 — Data layer + formatters
Capture the missing search fixture first (`?search=bit` → `test/fixtures/coinranking/coins_search.json`).
`CoinDto`/`CoinDetailDto` with a shared `double? _toDouble(dynamic)` tolerating String, num,
null and non-numeric. Dio client (`https://api.coinranking.com/v2`, connect + receive timeouts
10s), auth interceptor reading `String.fromEnvironment('COINRANKING_API_KEY')`, debug-only log
interceptor that redacts `x-access-token`, and `failure_mapper` implementing D4.
Formatters per D6/D7/D9 and `hexToColor` handling `#f7931A`, `f7931A`, `#000` (3-digit — present
in the fixture), 8-digit ARGB, null and garbage.
**Done + tests:** DTO parsed from the real fixtures, a nulled variant, and a non-numeric price;
marketCap boundary table (1e6, 999.994e9, 999.995e9, 1e12, null, `"abc"`); change and price
formatters; hexColor cases; failure mapper incl. 429 → `RateLimitFailure`.

### Slice 3 — Coin list + infinite scroll + states
`CoinListBloc` (Started / NextPageRequested / Retried), `CoinListPage` with `ListView.separated`,
`CoinRow` (icon · symbol · marketCap grey · price right-aligned · change pill), scroll-extent
threshold dispatching next-page events only (all math in the Bloc), full-screen loader, bottom
loader, `ErrorRetryView` ("Something went wrong" / "Try again", design `03-3.png`).
**Done + tests (`bloc_test`):** initial load; page-2 append; `hasReachedEnd` when a short page
returns; error → retry re-emits; no duplicate fetch while one is in flight.

### Slice 4 — Detail sheet + pull-to-refresh
Modal bottom sheet (D8) with its own Bloc: loading, error+retry, icon, name tinted with
`coin.color` via `hexToColor`, symbol, price, marketCap, change pill, description, "Read more".
`url_launcher` fires only after `Uri.tryParse` + an http/https scheme check, in external mode.
`RefreshIndicator` on the list resets to page 1 (browse only).
**Done + tests:** required widget tests **1** (null description → "No description") and **2**
(null websiteUrl → no "Read more").

### Slice 5 — Search  ← protect this slot's time
Fixed search field above the list, 1s debounce transformer, `restartable`, pagination within
results, pull-to-refresh disabled, Top-3 hidden, clear resets to browse, empty results →
"No coins found" (design `05-2.png`).
**Done + tests (`bloc_test`, deterministic via `wait:`/fakeAsync):** three rapid queries produce
exactly one repository call; clear resets to browse; empty results emit the empty state, not an
error; search page-2 appends; a stale browse page-2 response is discarded after a search starts.
Plus required widget test **3**: tapping Try again re-dispatches the failed event to the Bloc.

### Slice 6 — Top-3 + Invite Friends
`splitTopCoins` and `composeListItems` as pure functions over the sealed `ListItem` (D1, D2).
`TopThreeSection`: three cards (icon, symbol, price, change pill), hidden while searching.
`InviteRow`: person-add icon, tinted background, title + subtitle, tap → `share_plus` with
`https://www.7solutions.co.th/jobs`.
**Done + tests:** exact invite indices on a 200-item list (5, 10, 20, 40, 80, 160); a list of 4
gets no invite; invites also inserted in search mode; top-3 split extracts ranks 1–3 and the
main list excludes them; split not applied in search mode.

### Slice 7 — l10n sweep
`flutter gen-l10n` clean; grep `lib/` for raw user-visible strings; every message in
`app_en.arb` with a description.

### Slice 8 — Review
One adversarial review pass over the whole tree with fresh eyes, graded against the assignment
rather than against the plan → SHIP or FIX-REQUIRED. Blocking items are fixed, then only the
fixed items are re-verified.

### Slice 9 — Ship
README (run steps with `--dart-define` and how a reviewer supplies their own key, architecture
diagram, task status table with screenshots, DECISIONS summary, dependency justification, 3–4
line security note), full `run-verify-device` pass on phone and tablet, screenshots to
`docs/screenshots/`, `security-baseline` scan including a full-history secret grep.
**Then stop for final review before push.**

---

## Test matrix ownership

| Target | Kind | Slice |
|---|---|---|
| DTO parsing (real fixture, nulls, non-numeric) | unit | 2 |
| marketCap / change / price formatters, hexColor | unit | 2 |
| failure mapper incl. 429 | unit | 2 |
| `CoinListBloc` browse: load, append, end, error→retry | bloc_test | 3 |
| Detail: "No description"; no "Read more" | widget (required 1 & 2) | 4 |
| `CoinListBloc` search: debounce, clear, empty, pagination, stale guard | bloc_test | 5 |
| Error retry re-dispatches to the Bloc | widget (required 3) | 5 |
| `composeListItems` positions, `splitTopCoins` | unit | 6 |
| Loading spinner, bottom loader, empty search visuals | manual (`run-verify-device`) | 9 |

Widget tests are capped at exactly three (see `test-quality`); everything else UI-visual is
verified manually on a device.

## Backlog / deferred

Nothing deferred yet. Anything cut lands here with a reason before submission.
