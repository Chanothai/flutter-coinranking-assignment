# Progress Log

One row per slice, appended the moment that slice meets its definition of done — never in
advance. Slice scope and order come from [PLAN.md](PLAN.md); decisions referenced as `Dn` are in
[DECISIONS.md](DECISIONS.md).

**Definition of done** (per `CLAUDE.md`, applied to every row below): `flutter analyze` = 0 ·
the slice's tests green · loading / error / empty states handled · every user-visible string in
`lib/l10n/app_en.arb` · DECISIONS.md updated if an ambiguity was resolved · 1–3 conventional
commits with tests alongside their code.

Day started ~12:40 (planning), Human Gate 1 cleared 13:00. **Cut-ladder trigger: if slice 5
(search) has not started by 16:00**, the human is asked to invoke it — drop task 6, then task 7.
Never l10n, never tests for shipped code.

---

## At a glance

| Slice | Scope (assignment task) | Status | Commits | Tests (cumulative) | Analyze | Done | Time risk |
|---|---|---|---|---|---|---|---|
| 0 | Plan, decisions, architecture | ✅ Done | `58a95a7` | — | — | 13:01 | ahead |
| 1 | Scaffold, deps, lint, CI, l10n wiring (task 8 groundwork) | ✅ Done | `89bc187` `c392987` | 1 | 0 issues | 13:02 | ahead |
| 2 | DTOs, repository, network, formatters | ✅ Done | `b157264` `15d2ee1` | **98** (+97) | 0 issues | 13:19 | ahead |
| 3 | Coin list, infinite scroll, loading/error/retry (tasks 1, 3) | ✅ Done | `c413c40` `6fcd6d9` `c55a305` | **121** (+23) | 0 issues | 14:10 | ahead |
| 4 | Detail sheet + pull-to-refresh (tasks 2, 4) | ✅ Done | `e458f9c` `2eb6fed` | **148** (+27) | 0 issues | 14:45 | ahead |
| 5 | Search: debounce, pagination, empty, clear (task 5) | ✅ Done | `e8ad6b2` `0a4a5d9` | **165** (+17) | 0 issues | 16:00 | ahead |
| 6 | Top-3 section + Invite Friends (tasks 6, 7) | ✅ Done | `a3914b2` `0690c55` | **185** (+20) | 0 issues | 16:35 | ahead |
| 7 | l10n sweep (task 8) | ✅ Done | `ec165be` `b47e76a` | **186** (+1) | 0 issues | 16:47 | ahead |
| 8 | code-critic review, single pass + fixes | ✅ Done | `8ab528e` `5c30be3` + this doc commit | **190** (+4) | 0 issues | 17:25 | ahead |
| 9 | README, screenshots, device pass, security scan | ✅ Done | `4645b00` `a69d2c6` `0a0804b` + this doc commit | **190** (+0) | 0 issues | 21:30 | ahead |

All nine slices complete. Assignment tasks 1–8 shipped; nothing cut, nothing deferred by the
cut ladder.

Out-of-band (not slices): `d64f6a2` architecture diagrams + Bloc justification (D13),
`4464913` untracked `.claude/` and `KICKOFF_PROMPT.md` from the deliverable.

---

## Slice 0 — Plan · 13:01 · ahead

`docs/PLAN.md` (requirement checklist explicit + implicit, slice order, per-slice definition of
done, Dart contracts) and `docs/DECISIONS.md` (D1–D11) written in plan mode; the four required
ambiguities settled with the human at Human Gate 1: top-3 vs pagination (D1), invite position
semantics (D2), search state machine (D3), error taxonomy incl. 429 (D4).

Six further decisions surfaced from reading the real fixtures rather than the spec — the load-
bearing one is **D5**: coin icons are a mix of `.svg` (BTC, ETH, USDT, USDC, XRP) and `.png`
(BNB, SOL, TRX, HYPE, DOGE), and `cached_network_image` cannot decode SVG, so half of every page
would have rendered broken without `flutter_svg`.

Commit `58a95a7` also captured the API fixtures used from slice 2 onward.

---

## Slice 1 — Scaffold · 13:02 · ahead

**Shipped.** `flutter create` (android + ios only), dependencies resolved against Flutter 3.44.5
/ Dart 3.12.2, `very_good_analysis` at zero issues, l10n wired from the first slice rather than
retrofitted, `.gitignore` covering `.env*` / `*.keystore` / `key.properties`, app shell
(`App`, `theme.dart`, `bloc_observer.dart`, a 9-line `main.dart`), README stub.

Resolved versions: `flutter_bloc 9.1.1` · `bloc_concurrency 0.3.0` · `stream_transform 2.1.1` ·
`dio 5.11.0` · `equatable 2.1.0` · `intl 0.20.2` · `flutter_svg 2.3.0` ·
`cached_network_image 3.4.1` · `share_plus 13.3.0` · `url_launcher 6.3.2` · dev:
`bloc_test 10.0.0` · `mocktail 1.0.5` · `very_good_analysis 10.3.0`.

**Verified.** `flutter analyze` 0 · 1 test green (boots `App`, asserts the localized placeholder
renders) · format clean · `flutter build ios --debug --simulator` succeeded and the app was
installed and launched on the iPhone 17 simulator — both visible strings came from ARB.

**Deviations and judgement calls.**
- One lint disabled: `public_member_api_docs` — this is an application, not a published package.
- `intl` constrained to `^0.20.2`; `^0.20.3` does not resolve against `flutter_localizations`.
- CI's format step changed to `dart format … $(git ls-files '*.dart')`. Generated
  `app_localizations*.dart` land in `lib/l10n/` (synthetic packages are gone in this SDK) and are
  gitignored, so a repo-wide format check would have failed on a fresh CI checkout. Regeneration
  from a clean clone was verified.
- `required-resource-attributes: true` in `l10n.yaml`: an ARB entry without `@description` now
  fails generation, enforcing l10n discipline mechanically instead of by review.

---

## Slice 2 — Data layer + formatters · 13:19 · ahead

**Shipped.** `core/network/` (sealed `Failure` + `failure_mapper` implementing D4,
`AuthInterceptor`, `buildDioClient()` with 10s connect/receive timeouts and a debug-only log
interceptor that redacts the token), `core/utils/` formatters (D6, D7, D9 + `hexToColor` and
shared tolerant JSON helpers), `Coin` / `CoinDetail` entities, the abstract `CoinRepository`,
both DTOs, the remote data source and the repository implementation. Five failure messages added
to the ARB (consumed in slice 3).

**Tests: 97 added, 98 total, all green.** failure_mapper 13 · repository with mocktail-stubbed
dio 15 · json_parsing 12 · marketCap 11 · coin_dto 9 · auth_interceptor/dio_client 8 ·
coin_detail_dto 8 · hexColor 8 · price 7 · change 6. No network in `flutter test`.

marketCap boundary table, the trap from `project-gotchas` #3 — asserted, actual == expected:

| input | output |
|---|---|
| `1_000_000` | `$1.00 million` |
| `999_994_000_000` | `$999.99 billion` |
| `999_995_000_000` | **`$1.00 trillion`** — not `$1000.00 billion` |
| `999_995_000` | `$1.00 billion` |
| `999999.999` | `$1.00 million` |
| `1_000_000_000_000` | `$1.00 trillion` |
| `12345.67` | `$12,345.67` (no suffix) |
| `null` / non-numeric | `—` |
| `-2_500_000_000` | `-$2.50 billion` |

Mechanism: round to 2dp first, then promote if the rounded mantissa reaches 1000.

**Fixtures.** Captured `coins_search.json` (`status: success`, 28 coins) — it earned its keep
immediately: two coins carry `color: null` (absent from the browse fixture) and BTT's price
arrives as `"2.63134453917e-7"`, exponent notation inside a string. Both are now covered.
Hand-authored `coin_detail_nulls.json` for the null-everywhere path.

**New decision — D12, confirmed by the human at 15:00.** D4 assumed a missing key would return
401/403. Measured against the live API it does not: no header at all → HTTP 200 with real data
until the anonymous quota trips, then 429; empty header → 429; invalid key → 401. A reviewer who
forgets `--dart-define` would get an intermittently-working app reporting "Too many requests".
`AuthInterceptor` now rejects locally with `ClientFailure` before any network call, and the
`errorApiKey` message names the exact flag.

**Deviations.** `_toDouble` could not stay private (shared across two features' DTOs) and lives
as `toDoubleOrNull` in `core/utils/json_parsing.dart`. `prefer_initializing_formals` under
`very_good_analysis` forbids the `: _dio = dio` idiom, so the data source and repository expose
`final Dio dio` / `final CoinRemoteDataSource remoteDataSource`. `formatChange(-2.005)` renders
`-2.00%` because the double is really `-2.00499…`; correct behaviour, test expectation adjusted
to `-2.016 → -2.02%`.

**Not device-verifiable** — no UI in this slice. First `run-verify-device` pass is slice 3.

---

## Slice 3 — Coin list, infinite scroll, loading/error states · 14:10 · ahead

Assignment tasks **1** and **3**.

**Shipped.** `CoinListBloc` with its full future state shape (`mode` defaults to `browse`,
`query` and `topCoins` present but unused until slices 5 and 6, so those slices extend rather
than rewrite). `droppable()` on next-page, `restartable()` on started/retried. Composition root
wired in `app.dart` (`RepositoryProvider` → `CoinRepositoryImpl` → `buildDioClient()`).
`CoinListPage` + `CoinRow` + `ChangeBadge`; `core/widgets/` gained `CoinIcon`, `LoadingIndicator`
/ `BottomLoadingIndicator`, `ErrorRetryView`, `MaxContentWidth`; `core/utils/failure_message.dart`
maps failures to localized text in the presentation layer.

`copyWith` carries explicit `clearFailure` / `clearNextPageFailure` flags, because
`copyWith(failure: null)` cannot express removal — a classic Bloc state bug avoided by design.

**Tests: 23 added, 121 total, all green.** 15 in the Bloc file, asserting full state sequences
against a mocktail-mocked repository — including `counts the top-three coins in the offset so no
coin is fetched twice` (pre-wiring D1 for slice 6), `fetches once only when the scroll listener
fires twice in a row` (proves `droppable`), `emits nothing and calls nobody once the end of the
list is reached`, and next-page failure keeping loaded coins while reporting at the bottom. Plus
7 failure-message tests and 1 change-formatter boundary. No widget tests added — the three
allowed ones belong to slices 4 and 5.

**Device pass (iPhone 17 simulator, live API).** Screenshots in `docs/screenshots/`.
- Both icon paths render: SVG (BTC, ETH, USDT, XRP) and PNG (BNB, SOL, TRX, HYPE, DOGE).
- Infinite scroll fetched offsets 20/30/40 exactly once each under a real scroll listener.
- Bottom spinner visibly distinct from the full-screen loader.
- Error → **Try again** → recovery confirmed end to end by pointing the base URL at a dead port,
  then standing up a local stub. `dio_client.dart` was reverted afterwards and is unmodified.
- Landscape at 874pt: content capped at 640 and centred. Text scale 1.3: no overflow.

**Three defects found by running it, fixed in `c55a305`** — none of which the unit tests would
have caught: prices truncating to `$63…`; infinite scroll unable to start when 10 rows do not
fill the viewport; and `formatChange` pairing a green up arrow with `-0.00%`. The last is real
Coinranking behaviour, not hypothetical — an unmoved coin arrives as the string `"-0.00"`, which
parses to IEEE **negative zero**, and `-0.0 < 0` is false, so the arrow pointed up beside a minus
sign. The formatter now collapses both zeros, so USDC reads `+0.00%`.

**Known limitation — USDC renders as a solid black circle.** Its SVG styles fills through a CSS
`<style>` block; `vector_graphics_compiler` (1.2.6 and 1.3.0) logs `unhandled element <style/>`
and drops it, so class-based fills collapse to black. No `flutter_svg` option fixes this — it
would need CSS pre-processing over the fetched bytes. Affects 1 coin in 10 on page 1. Documented
rather than hacked around; revisit only if slice 8 or 9 has spare time.

**Deviations and judgement calls.**
- All six failure types get their own localized message (an exhaustive `switch`), rather than
  only rate-limit and missing-key. This keeps the three other ARB strings live instead of dead.
- `coinListTitle` and `placeholderMessage` removed from the ARB: the design has no app bar and
  the placeholder page is gone.
- Theme seed changed to `#6750A4`. The designs' surface is `#FEF7FF` and their "Try again" is
  `#6750A4` — that is the Material 3 baseline scheme, not the blue slice 1 assumed.
- **Coin icons are deliberately not clipped to circles.** Coinranking's artwork carries its own
  shape (SOL and wstETH are rounded squares, ETH is a diamond) and the design preserves it;
  `ClipOval` would shave their corners.
- The change pill is ~16pt wider than the design's because it contains the arrow — that is D6,
  chosen to satisfy task 1's explicit "red down arrow / green up arrow" wording.

---

## Slice 4 — Detail sheet + pull-to-refresh · 14:45 · ahead

Assignment tasks **2** and **4**.

**Shipped.** `CoinDetailBloc` (`CoinDetailRequested` / `CoinDetailRetried`, both `restartable()`),
scoped to the sheet's route so closing it cannot touch the list's scroll position or pagination.
`showCoinDetailSheet()` + `CoinDetailSheet`: modal bottom sheet over the dimmed list (D8) with a
drag handle, the coin icon at 64pt, the **name tinted with `coin.color`** through the existing
`hexToColor` (this is how task 2's colour requirement is satisfied — stated in a comment at the
`TextSpan`), the symbol in grey parentheses, the change pill top-right, bold `Price:` /
`Market Cap:` labels, the description and "Read more". Loading and error+retry live *inside* the
sheet. `RefreshIndicator` on the list dispatching `CoinListRefreshed`, and
`debugShowCheckedModeBanner: false`.

`_loadFirstPage` is now shared by started / retried / refreshed, with an `isRefresh` flag that only
picks the spinner: a refresh keeps the list on screen under the indicator, a cold start replaces it
with the full-screen loader. The coins are **replaced**, never appended, and `hasReachedEnd` is
recomputed, so a user who had scrolled to the end can paginate again.

**Security (`security-baseline` M4).** `parseExternalUrl` in `core/utils/` is the only path to
`url_launcher`: it trims, `Uri.tryParse`s, and returns a URL only for an absolute `http`/`https`
one. Anything else — `javascript:`, `file:`, `tel:`, a custom scheme, a scheme-less string, blank —
returns null and **the link is not rendered at all**, so an unvalidated string can never reach the
launcher. Launch mode is `externalApplication`; a refused launch shows a localized snack bar.

**Tests: 27 added, 148 total, all green.** 12 `parseExternalUrl` cases (including the three
attack-shaped schemes), 6 `CoinDetailBloc` (`[loading, success]`, the uuid it asks for,
`[loading, failure]`, retry clearing the failure, and a `restartable()` proof that a slow first
answer cannot overwrite a newer one), 7 refresh `bloc_test`s (replaces rather than appends, offset 0,
`hasReachedEnd` reset, `nextPageFailure` cleared, list kept on screen while refreshing, failed
refresh → full-screen error with the indicator retracted, ignored in search mode), and the **two
required widget tests**, pumped through `test/helpers/pump_app.dart`.

| Required widget test | Asserts |
|---|---|
| 1 — `shows "No description" when the coin has no description` | `description: null` renders the localized fallback |
| 2 — `shows "Read more" only when the coin has a usable website` | present for `https://bitcoin.org`; **absent** for `null`; absent for `javascript:alert(1)` |

Test 2 asserts the positive case first on purpose: absence assertions alone would pass on a sheet
that never renders the link.

**Device pass (iPhone 17 simulator, live API).** Screenshots `docs/screenshots/02-detail-sheet.png`
and `04-pull-to-refresh.png`.
- Tapping BTC issued exactly one `GET /v2/coin/Qwsogvtv82FCd` (token redacted in the log) and the
  sheet rendered real data over the dimmed list.
- "Read more" opened **Safari**, not an in-app view (`◀ Mobile Assignment` in the status bar);
  returning left the sheet exactly as it was, and dismissing it fired no further requests.
- Pull-to-refresh: indicator over the still-visible list, one request at `offset=0`, prices
  changed ($63,723.26 → $63,732.84), list back at the top.
- Landscape: the sheet is capped at 640 and centred, not full-bleed. At the largest iOS content
  size (~1.35×) the labels wrap onto two lines with no overflow and no clipping.
- **Not seen on device: a coin with a null description or website.** Ranks 1–120, 500–520,
  1500–1520 and 3000–3020 were sampled against the live API; every one had both fields except
  **DX (DxChain Token), rank 1512, `websiteUrl: null`** — 151 pages down the infinite scroll, so it
  is not reachable by hand. The fallbacks rest on the two widget tests and on the
  `coin_detail_nulls.json` DTO tests, not on a sighting. Slice 5's search will make DX reachable.

**Deviations and judgement calls.**
- **A failed refresh shows the full-screen error**, discarding the visible list, rather than a
  banner over stale coins. Task 4 calls refresh a reload of all coin data, so a half-refreshed list
  would be a lie about what is on screen; **Try again** replays it (task 3). Recorded here rather
  than as a new decision because it lives inside D8/D4 rather than contradicting them.
- The sheet shows its own spinner instead of pre-filling from the list's `Coin` while the detail
  request is in flight. Pre-filling would render a coin whose price came from a different request
  than its description.
- `kLinkColor` (`#1D9AF3`, sampled from `02-1.png`) is outside the `ColorScheme`: the design's link
  is web-link blue, and a link tinted with the app's purple `primary` stops reading as a link.
  `bottomSheetTheme.dragHandleSize` widened to 48×4 to match the design; the sheet's background
  needed nothing — Material 3's `surfaceContainerLow` is already the design's `#F7F2FA`.
- **Design details not matched.** The mockup's description renders `"Digital Gold"` in bold, i.e.
  rich text inside the paragraph; the API returns plain text (the emphasis is the designer's), so
  the description is rendered as plain text. Its greys are lighter than Material's
  `onSurfaceVariant` (`#9A9A9A` vs `#49454F`); the darker scheme colour was kept for consistency
  with the list rows shipped in slice 3 and for contrast.
- `ChangeBadge` is imported across features (`coin_list/presentation/widgets` → the sheet) rather
  than duplicated or moved: presentation-to-presentation reuse breaks no layer rule, and moving it
  would have churned slice 3's files for no behavioural gain.

---

## Slice 5 — Search · 16:00 · ahead

Assignment task **5**.

**Shipped.** Search as a *mode* of `CoinListBloc` (D3), not a second Bloc — the two events
(`CoinListSearchQueryChanged`, `CoinListSearchCleared`) join the existing pipeline, so
pagination, error handling, retry and slice 6's invite composition are shared rather than
duplicated. The transformer is the whole of task 5's debounce requirement:

```dart
EventTransformer<E> debounceRestartable<E>(Duration duration) {
  return (events, mapper) => restartable<E>()(events.debounce(duration), mapper);
}
```

`.debounce` collapses the burst of keystrokes; `restartable()` abandons a request a newer query
has superseded. No `Timer` exists anywhere in the widget layer. `CoinSearchField` is a *sibling*
of the list, not a header inside it, which is what makes it fixed; it reports keystrokes through
`onChanged` (a controller listener would also fire on cursor moves and cost a request per tap
into the field). `EmptyView` renders "No coins found" for a search that matched nothing — a
distinct state, with no Try again, because retrying the same query returns the same nothing.
`RefreshIndicator` gets a `notificationPredicate` that refuses the notification in search mode,
so the indicator never engages at all; the Bloc keeps its own guard as well. The list jumps back
to the top whenever the mode or query changes.

Two behaviours were designed rather than discovered, and both are tested:

- **Clearing restores the browse list from a snapshot** taken on the way into search mode. No
  request, no spinner, and the rate-limited free tier is spared a call per abandoned search. If
  there is nothing worth restoring (the ranking never loaded, or it had failed) the first page
  is fetched instead.
- **A query still waiting out its debounce cannot fire after the field is emptied.** The empty
  query travels down the debounced pipeline too, purely so it *supersedes* whatever is waiting
  there; the immediate return to browse is the separate, undebounced `CoinListSearchCleared`.
  Without this, typing "bit" and clearing 300 ms later flips the list back to search results a
  second afterwards. This covers the *waiting* query only — a request already **in flight** when
  the clear arrives was still able to land on top of the restored ranking, which slice 8 fixed
  (B1) with a staleness guard in `_fetchFirstPage` and two more rows in this group.

**Tests: 17 added, 165 total, all green.** 16 Bloc rows plus the third and final allowed widget
test. The debounce rows drive a `FakeAsync` clock (`fake_async` added as a dev dependency)
instead of sleeping — `blocTest`'s `wait:` is a real `Future.delayed`, which `test-quality`
rule 3 rejects for timing assertions. A `_SeededCoinListBloc` subclass provides what `blocTest`'s
`seed:` gives, since these tests cannot use `blocTest` at all.

| Group | Rows |
|---|---|
| debounce | one request for the last of three keystrokes (and none at 900 ms) · the window restarts on every keystroke · the query is trimmed · a whitespace-only query is ignored |
| results | replaces the list in search mode · drops the Top-3 section · empty results are a success, not a failure · a superseded search never reaches the screen · **retry replays the search, not the ranking** · refresh ignored |
| pagination | next page carries the same query at offset 10 · **a browse page landing after a search has taken over is discarded** |
| clearing | ranking restored immediately and without a request · a query still inside its window is cancelled by a clear · the ranking is loaded when there is no snapshot · clearing while browsing does nothing |

Required widget test **3 of 3** (budget now exhausted): tapping *Try again* is asserted against a
Bloc that records its events — `CoinListRetried` arrives, the failed request is re-issued, the
error view goes and the coin appears.

Mutation-checked rather than assumed: replacing the transformer with a bare `restartable()`
fails 3 rows; deleting the stale-response guard fails the race row.

**Device pass (iPhone 17 simulator, live API).** Screenshots `docs/screenshots/05-search-results.png`
and `05-search-empty.png`.

- Typing `b`,`i`,`t` 240 ms apart produced **exactly one** request,
  `?limit=10&offset=0&search=bit`, measured **1.075 s after the last keystroke** — not one per
  character. (An earlier accidental run in a Thai keyboard layout typed three characters and also
  produced exactly one request, which is the same proof from a different angle.)
- Pagination inside results: `offset=10&search=bit` fired to fill the viewport, `offset=20&search=bit`
  on scroll, with the search field staying fixed while the rows moved under it.
- Pull-to-refresh while searching: a full over-drag produced **no indicator and no request**. The
  same gesture after clearing produced the indicator and `offset=0` — so the disabling is real and
  task 4 still works.
- Clear button: field emptied, ranking back on screen, **zero requests** — the snapshot restore.
- Typing "bit" and clearing 350 ms later: no `search=bit` request ever fired.
- Nonsense query (`zzzz`): "No coins found", not the error view.
- Sub-cent prices from real search results render correctly (BTT at `$0.00000026`), which is D9
  meeting live data for the first time.

**Slice 4's one unverified claim is now closed.** DX (DxChain Token) is unreachable —
Coinranking's `?search=` returns nothing for `DX`, `Dx`, `DxChain` or `dxchain`, and rank 1512
is now a different coin, so DX appears to have been dropped from the searchable set entirely.
Scanning ranks 1500–1540 through the detail endpoint found three coins with `websiteUrl: null`,
of which **NRG (Energi)** is searchable by both symbol and name. Searching `nrg` in the app and
opening it rendered the description and **no "Read more"** — `docs/screenshots/02-detail-no-website.png`.
The null-website fallback now rests on live data, not only on widget test 2.

**Deviations and judgement calls.**
- The empty state is scoped to search mode. A browse list that came back empty still renders the
  (empty) refreshable list rather than "No coins found", so pull-to-refresh remains available in
  the only state that could recover from it.
- `fake_async` is a new dev dependency. It was already in the lockfile transitively via
  `flutter_test`; declaring it satisfies `depend_on_referenced_packages`.
- **`await bloc.close()` deadlocks inside `testWidgets`** and cost ~20 minutes to diagnose: the
  binding only flushes microtasks while frames are pumped, so awaiting a microtask-completing
  future with no pump after it hangs the test for the full 10-minute `pumpAndSettle` timeout.
  The widget test lets `BlocProvider(create:)` own the lifecycle instead, exactly as the slice 4
  detail tests do; a comment in the test records the trap.
- Re-searching a query identical to the current one is allowed to refetch. Guarding it would save
  a request in a case a user cannot easily produce (the field must return to the same string), and
  the guard would have to reason about in-flight state to stay correct.

---

## Slice 6 — Top-3 section + Invite Friends · 16:35 · ahead

Assignment tasks **6** and **7** — the assignment's real design test, so the list's shape is
decided by two pure functions in `coin_list/presentation/composition/` over a sealed `ListItem`,
and `build()` only pattern-matches the answer.

```dart
({List<Coin> top, List<Coin> rest}) splitTopCoins(List<Coin> firstPage);  // D1
List<ListItem> composeListItems(List<Coin> coins);                        // D2
```

**Shipped.** `splitTopCoins` runs on the first page in browse mode only: ranks 1–3 become
`topCoins`, the other seven start the main list, and `hasReachedEnd` still comes from the raw
response length because page 1 consumes ten coins while contributing seven. `composeListItems`
walks the coins and claims 1-based rows **5, 10, 20, 40, 80, 160** for an `InviteListItem`, so
coins shift down and the invite genuinely *is* that row. Because it takes only a `List<Coin>` —
no mode, no flag — search results get their invites from the same code path, which is the whole
of task 7's "also appear in search results". `TopThreeSection` (three cards: icon, symbol, price,
change pill, each opening the detail sheet) and `InviteRow` (person-add icon, tinted background,
title and subtitle in the accent colour, share sheet on tap) render them.

The seams slices 3 and 5 pre-wired were used as-is: the offset math already counted `topCoins`,
and the search handlers already emptied it. Nothing was re-plumbed.

**Tests: 20 added, 185 total, all green.** 17 composition unit tests plus 3 Bloc rows; the widget
budget stayed at the three required ones (`test-quality` rule 8).

| Group | Rows |
|---|---|
| `composeListItems` | the **complete** set of invite positions on a 200-coin list is `[5, 10, 20, 40, 80, 160]` · rows 15/25/30/35/45/100/120 are coins, so a `+5` progression fails · every coin survives in order · the whole composed shape of a 12-coin list spelled out · 4 coins → no invite · 5 coins → exactly one, on row 5 · empty → nothing · search results produce identical positions · a 7-result page still gets row 5 · the input list is not mutated |
| `splitTopCoins` | first three lifted, seven left · no top coin also in the list · ranks 1–3 / 4–10 in order · exactly three → empty list · fewer than three → shorter section · empty page · input untouched |
| `CoinListBloc` | page 1 emits `topCoins` 3 + `coins` 7 and the two together are the page · page 2 appends whole, leaving the section at three and the list starting at rank 4 · search results are never split · the section is hidden by a search and restored by a clear |

Mutation-checked rather than assumed: replacing `*= 2` with `+= 5` fails 4 rows, and moving the
insertion test off by one (`items.length` instead of `items.length + 1`) fails 5.

**Existing rows updated, not deleted.** Ten Bloc rows asserted the pre-split browse shape
(`coins: pageOne`); they now assert `topCoins: 3 / coins: 7`, which is the behaviour D1 always
specified and slice 3 pre-wired for. Nothing was weakened — the first-page row gained an
assertion that the section and the list together are exactly the ten coins the API returned.

**Device pass (iPhone 17 simulator, live API).** Rows were **counted**, not eyeballed.

- Top-3 = BTC, ETH, USDT; the main list starts at **BNB, rank 4**, and none of the three appears
  in it. Requests went out at offsets 0, 10, 20, 30, 40 — one each, so the split does not cost a
  refetch (`docs/screenshots/06-top-three-section.png`).
- Invite counted at rows **5** (SOL→invite→TRX), **10** (USDS→invite→LEO), **20**
  (USD1→invite→USDE) and **40** — the row above the fourth invite was **PAXG**, and the API
  confirms PAXG is rank 39, which is coin 36 of the main list: 36 coins + 3 earlier invites = row
  39, so the invite is row 40 (`docs/screenshots/07-invite-row.png`).
- Searching `bit`: the Top-3 section **disappears**, and the invite lands on rows 5 and 10 of the
  results (`docs/screenshots/07-invite-in-search.png`). Clearing restores the section and the
  ranking with **zero** requests — slice 5's snapshot restore still holds.
- Share sheet: proven exactly, not by impression. The sheet's *Copy* was tapped and the clipboard
  pasted back into the search field, which rendered `https://www.7solutions.co.th/jobs`.
- Tapping the BTC card issued `GET /v2/coin/Qwsogvtv82FCd` and opened the same detail sheet a row
  opens.
- Largest iOS content size (~1.35×) and landscape at 874pt: three cards, no overflow, content
  still capped at 640 and centred. Zero `RenderFlex` or exception lines in the whole session log.

**Deviations and judgement calls.**
- **The Top-3 section does not scroll away.** It is a sibling above the `ListView`, as design
  `07-1.png` shows it — that frame has the list scrolled to rank ~12 with the section still on
  screen. It costs ~120pt in landscape, where about two and a half rows remain visible; the
  alternative (a header item inside the list) would have put index arithmetic between the pure
  function and the renderer, which is the one thing this slice exists to avoid.
- `IntrinsicHeight` around the cards so a longer price on one card cannot leave its neighbours
  shorter, and the change pill sits in a `FittedBox` — a third of a phone's width is the one place
  the pill can genuinely run out of room at 1.3× scale.
- `CoinRow`'s `_horizontalPadding` and `_gap` became public constants. The invite row lines its
  icon and title up with the coin rows around it by reading them rather than repeating 16 and 12.
- **Design details not matched.** The design's invite accent is a more saturated violet (~`#4500AB`
  for the title, `#8D6DC8` for the subtitle) than the app's `colorScheme.primary` (`#6750A4`); the
  scheme colour was kept for consistency with every other accent in the app. Only the row's
  background is taken from the design literally (`#EDE7F6`, `kInviteBackgroundColor`) because no
  generated token is close enough — `secondaryContainer` is more saturated, `surfaceContainerHighest`
  greyer. The card background needed no constant at all: the design's `#F7F2FA` **is** this
  scheme's `surfaceContainerLow`.
- `inviteSubtitle` was reworded to the design's "Get bonus coins for each friend!" — the ARB
  placeholder written in slice 1 said something else.
- `ShareParams.sharePositionOrigin` is anchored to the tapped row. Without it an iPad popover
  points at the middle of the screen; it is ignored elsewhere.
- Tablet width itself is still unverified on a real iPad simulator; the 640 cap was exercised in
  landscape only. Slice 9's full `run-verify-device` pass covers it.

---

## Slice 7 — l10n sweep · 16:47 · ahead

Assignment task **8**. An audit, not a retrofit: l10n was wired in slice 1 and every slice put
its strings in the ARB as it landed, so the job was to *prove* that and fix what slipped past.

**One real hit, and it was the interesting one.** Every other user-visible string in `lib/` was
already localized. The market-cap suffix was not: `formatMarketCap` built `$1.28 trillion` by
interpolating an English noun around a formatted number, so **"million", "billion" and
"trillion" had never reached the ARB** — words that sit on every row of the list (design
`01-1.png`) and on the detail sheet. A grep for `Text('…')` would never have found them; they
were in `core/utils/`, three lines from the `intl` pattern that made them look like formatting.

They are now three ARB messages with a typed placeholder, and deliberately *whole* messages
rather than a number plus a noun:

```json
"marketCapTrillion": "{amount} trillion",
"placeholders": { "amount": { "type": "String", "example": "$2.46" } }
```

`formatMarketCap(l10n, value)` takes `AppLocalizations` for exactly the reason `failureMessage`
does — a word on the screen is presentation, not arithmetic — and the D7 boundary/promotion
table it is tested against did not change. The alternative, concatenating in the widget, cannot
express a locale that puts the unit before the amount.

**ARB after the pass: 21 messages, all referenced, all described.** Checked key by key against
`lib/`: no orphans, so nothing was deleted; nothing was merged beyond the market-cap change.

- `errorGenericTitle` → **`errorGeneric`**. It is the message above *Try again*, not a title —
  the `Title` suffix was a leftover from a two-line error view that never shipped, and every
  sibling key reads `error<Cause>`. `failure_message.dart` and its test moved with it.
- Descriptions rewritten to say **when** the string appears (`required-resource-attributes`
  enforces that a description exists, not that it is useful): "shown above the Try again button
  when the API answers HTTP 429", not "the rate limit message". `appTitle`'s description no
  longer claims an app bar the design does not have.
- Reordered into groups — app · errors + retry · list · search · invite · detail — instead of
  the order the slices happened to land in. ARB is strict JSON, so the grouping is positional
  and carried by the descriptions; no comment syntax exists to label the sections.

**Copy checked against the designs**, all four exact: "Something went wrong" and "Try again"
(`03-3.png`), "No coins found" (`05-2.png`), "Invite Friends" / "Get bonus coins for each
friend!" (`07-1.png`), plus "Search" (`05-1.png`) and "Price:" / "Market Cap:" / "Read more"
(`02-1.png`). No developer-ese anywhere: the failure messages name a cause and an action, and
the one that mentions `--dart-define=COINRANKING_API_KEY` does so on purpose (D12).

**Deliberately left as literals**, each now documented in the code so it reads as a decision
rather than a miss: the em dash (`kEmDash`) and the `%`, `$` and grouping patterns are number
formatting, not prose; `' (${coin.symbol})'` and the space after a bold `Price:` are punctuation
between two differently-styled `TextSpan`s, where the ARB message owns the colon and the
translator owns the punctuation; and the non-UI strings — `kInviteShareUrl`, the `x-access-token`
header name, `'/coins'`, `'success'`, the redacted dio log lines, the `bloc` `log` name and the
`DioException` message behind `ClientFailure` — never reach a screen.

**Mechanism verified rather than assumed.**
- `flutter gen-l10n` runs clean.
- Both generated files were **deleted** and a bare `flutter pub get` brought them back
  (`generate: true`), so a reviewer cloning the repo — where they are gitignored — gets them.
- Every import is `package:mobile_assignment/l10n/app_localizations.dart`; no relative path that
  only resolves on this machine.
- `AppLocalizations.localizationsDelegates` (which pulls in the three `Global*` delegates, so
  framework strings like the refresh and text-selection labels are localized too) and
  `supportedLocales` are both registered in `app.dart`, with `onGenerateTitle` for the app name.
- `nullable-getter: false` holds: 12 `AppLocalizations.of(context)` call sites, not one `!`
  or `?.` among them.

**Tests: 1 added, 186 total, all green.** A round trip through the delegate asserting the three
market-cap messages render `$12.35 million` / `$227.78 billion` / `$2.46 trillion`, so the ARB
edit is covered and not merely the Dart. The 11 existing `formatMarketCap` rows were rewired to
the new signature — expectations unchanged, which is the point. The widget-test budget stayed at
three (`test-quality` rule 8).

**No second locale, on purpose.** The assignment asks for English; a half-translated `app_th.arb`
would be a liability, and the invite copy and error wording would need a real translator. The
structure now makes adding one a file drop: no `Intl.message` calls, no string surgery around
localized fragments, and the one message with runtime data is parameterized — noted for the
README rather than acted on.

**Not device-verifiable beyond a rerun.** The only rendered change is the market-cap text, which
is byte-identical to what slices 3 and 4 were verified with; the unit table proves that. Flagged
for the slice 9 device pass anyway: glance at a list row and the detail sheet's `Market Cap:`
line to confirm the suffix still reads `$2.46 trillion`.

---

## Slice 8 — code-critic pass + fixes · 17:25 · ahead

One review pass over the whole tree, fresh context, no second pass by design. **Verdict:
FIX-REQUIRED** — one blocking bug, three should-fix items, one nice-to-have. All five are
resolved or explicitly deferred below.

**B1 (blocking) — clearing the search mid-request overwrote the ranking.** `restartable()` is
registered per event *type*, so `CoinListSearchCleared` never cancelled the in-flight
`CoinListSearchQueryChanged` handler; they are different `on<>` registrations. Tapping the X
while the search spinner showed restored the ranking and then let the late search response
repaint it — in **browse** mode, so the search hits landed in the **Top-3 section**, the field
was empty and refresh was re-enabled. Tasks 5 and 6 broken at once, in a window of a few hundred
milliseconds that a user hits by doing nothing unusual.

`_onNextPageRequested` had had the guard since slice 5; `_fetchFirstPage` had not. It now
captures `(mode, query)` before awaiting and drops the answer on **both** the success and the
failure path if the list moved on. Checked caller by caller: started / refreshed capture
`(browse, '')`, a retry captures whichever list failed, the search captures `(search, query)`,
and the clear's own reload captures `(browse, '')` — every caller emits the list it is fetching
for *before* calling, so the capture is the request's own identity, never a later one's.

The existing "cancelled inside the debounce window" row is why this shipped: it covers the query
that never left the debouncer, which the empty query superseding it already handled. Two rows
added for the case that bites, both **verified to fail without the fix** (`Actual` showed the
ranking repainted with `SRCH*` coins, and the failure path showed the error over a restored
list):

| New row | What it pins |
|---|---|
| `stays on the ranking when the search request is already in flight as the clear arrives` | the response lands **300 ms after the clear**, inside the only window that matters, and is discarded |
| `keeps the restored ranking when the abandoned search fails after the clear` | the same race on the failure path: no error view over a perfectly good ranking |

The 300 ms is load-bearing and commented as such: the empty query the field also sends travels
down the debounced pipeline, and when *it* arrives a second later `restartable()` does cancel the
search handler. A test that waited longer would prove nothing. Slice 5's write-up above was
reworded — it claimed abandoned queries could not fire at all, which was only ever true inside
the debounce window.

**S2 — one malformed coin ended the list for good.** The data source drops an entry that is not
a coin object (so one piece of junk cannot fail a page), and the Bloc read end-of-data off the
**parsed** length: a full page of ten with one unusable entry looked like the last page, and
pagination stopped silently and permanently — no error, no spinner. D1 says that signal comes
from the response.

Fixed by returning the raw count, not by keeping the junk: `getCoins` now returns a `CoinPage`
(`coins` + `receivedCount`), the data source reports how many entries the API sent alongside the
DTOs it could read, and `_isLastPage` compares `receivedCount` with the page size. The
alternative — parsing every entry defensively into a placeholder `Coin` — would put a nameless,
priceless, *tappable* row in the ranking whose detail request would 404. Dropping the entry was
always right; only the count was wrong. `PLAN.md`'s slot-0 sketch of the contract
(`Future<List<Coin>> getCoins(...)`) is superseded here rather than edited, since the plan
records what was planned.

**S3 — `CoinDetailBloc` had B1's mistake.** Two `restartable()` registrations, one per event
type, so a retry could not cancel a slow first request. Harmless today (same uuid, same payload)
but slice 4's write-up sells a `restartable()` proof, so the code was made to match the claim:
one handler over the sealed `CoinDetailEvent`. Its test turned out not to prove the claim either
— the losing answer's attempt number was read *after* the await, so both requests reported the
same value and the row passed whichever answer landed last. Read before the await, it fails on
the old registration and passes on the new one.

**S6 — D11 said "no widget tests beyond the required three" while four existed.** The fourth is
`test/widget_test.dart`, a composition-root smoke test, not a UI test; D11 now says so and says
why it is worth keeping (nothing else covers the hand-wired graph). **S7** — eight broken image
links in `docs/ASSIGNMENT.md`: the files live in `docs/assignment_assets/`. Paths fixed, nothing
else in that file touched.

**Deliberately not done.**
- The nice-to-have latch around `_fillViewport`'s `addPostFrameCallback`. It is correctly
  bounded already (the Bloc no-ops, and a no-op emits no state, so nothing loops); the cost is
  an event per frame in a few states. Any change here invalidates the tablet/landscape
  fill-viewport behaviour verified on device in slice 3, and would have to be re-verified in
  slice 9 for a saving no user can perceive. Recorded, not silently skipped.
- Out of scope by instruction, unchanged: the USDC black-circle SVG (slice 9 captions it), icon
  caching asymmetry, the ≥1000-trillion market-cap promotion, the negative-price sub-cent path.

**Tests: 4 added, 190 total, all green. `flutter analyze` 0 issues. Format clean.** Two of the
four are B1's, one pins `receivedCount` at the repository boundary (nine coins out of a
ten-entry page), one pins `hasReachedEnd: false` for that page at the Bloc.

**Nothing new to see on device.** Every fix is a race or an arithmetic correction, none of it
repaints anything by itself. Worth a glance during the slice 9 pass: type a query, tap the X
while its spinner is up, and confirm the ranking stays the ranking with ranks 1–3 in the Top-3
section.

---

## Slice 9 — Ship · 21:30 · ahead

The full `run-verify-device` script on **both** form factors, the whole screenshot gallery
retaken, `security-baseline` run for real, and the README written last so it could only claim
what had already been seen.

### Device pass — iPhone 17 simulator (iOS 26.5, 402×874), live API

Driven end to end with real touch events, with the request log watched throughout, so every
claim below is a count rather than an impression.

| Check | Result |
|---|---|
| Cold start | full-screen loader, then ten coins; `offset=0` once |
| Pagination | `offset=0,10,20,30,40` — **one request each**, no duplicate rows |
| Bottom loader | visible under the last row while the next page is in flight, list still on screen |
| Error → **Try again** → recovery | HTTP 500 → "Coinranking is not responding right now"; the retry re-issued `offset=0` and the ranking appeared |
| Pull-to-refresh | indicator over the still-visible list, one `offset=0`, prices changed |
| Detail sheet | one `GET /v2/coin/Qwsogvtv82FCd`; **"Read more" opened Safari**, not an in-app view; returning left the sheet untouched and fired nothing |
| Search `bit` | **exactly one** request, `?limit=10&offset=0&search=bit`, **1.057 s after the last keystroke** |
| Search pagination | `offset=10` then `offset=20` with the same query; the field stayed fixed while rows moved |
| Refresh while searching | full over-drag → **no indicator, no request**; the same gesture after clearing produced both |
| Clear | ranking restored, scrolled to top, **zero requests** (the snapshot restore) |
| Empty state | `zzzqx` → "No coins found", not the error view |
| Top-3 | BTC / ETH / USDT in the section, main list starting at **BNB, rank 4**, none of the three repeated below |
| Invite rows | counted at rendered rows **5, 10, 20** in the ranking, and **5, 10** in the `bit` results |
| Share sheet | *Copy* → pasted back into the search field → `https://www.7solutions.co.th/jobs`, exactly |
| Software keyboard | brought up over the search results: the list shrinks above it, nothing is covered or clipped |

**B1 held, under a test built so it could not pass by luck.** The plain attempt against the
live API leaves a race window of a few hundred milliseconds, which is not proof. So a loopback
proxy in front of the real API added a deliberate 3 s delay: the search request left after the
1 s debounce, the **X was tapped 1.53 s later — with the spinner on screen** — and the search
response landed ~1.5 s after that. The ranking came back with ranks 1–3 in the Top-3 section
and **stayed** across six seconds of screenshots. Nothing repainted itself. The same proxy
produced the honest full-screen-loader, bottom-loader and error→recovery captures, with real
Coinranking data behind them; `dio_client.dart`'s base URL was pointed at it temporarily and is
byte-identical to before.

**Market-cap suffix after the slice 7 l10n change — verified on both surfaces**: a list row
reads `$1.28 trillion` (BTC in the `bit` results), `$81.65 billion` (BNB), `$583.87 million`
(BTW), and `$579,733.00` with no suffix below a million; the detail sheet's `Market Cap:` line
reads **`$1.28 trillion`**. The l10n change is invisible, which is the point.

Slice 4's null-website fallback was re-confirmed on live data: searching `nrg` and opening
**Energi** renders the description and **no "Read more"**.

### Device pass — iPad Pro 11" simulator (834×1194), the last carried risk

Never verified before this slice, and "Responsive UI (multi-screen size support)" is an
explicit evaluation criterion. **Nothing needed fixing.**

- **Portrait (834pt) and landscape (1194pt)**: the 640pt cap centres the content with real
  margins on both sides rather than stretching rows across the full width. The search field,
  the Top-3 cards and the list all sit inside the same column.
- **Top-3 cards** flex across three columns at both widths with no overflow.
- **Detail sheet** is width-constrained and centred, not full-bleed — D8 as specified.
- **Text scale**: raised to `extra-extra-extra-large` (~1.35×, above the 1.3 target) in both
  orientations. Rows, cards, the invite row and the sheet all grow without clipping; no
  overflow line anywhere.
- **Share sheet** renders as a popover with its arrow **anchored to the tapped invite row** —
  `ShareParams.sharePositionOrigin`, added blind in slice 6, doing exactly what it was added
  for on the only device that shows it.

**Session logs across all five runs (three iPhone, one iPad, one proxy run): zero `RenderFlex`
lines, zero overflow lines, zero exceptions.**

### Fixed during the pass

**Android release builds had no network permission.** Flutter's template declares
`android.permission.INTERNET` in the **debug and profile** manifests only — the tool needs it
for the VM service — and leaves `src/main/AndroidManifest.xml` without it. Every screen in this
app is backed by an HTTPS API, so a release APK would have failed every request while debug
builds worked perfectly. Found by the `security-baseline` M8 permission audit (which looks for
*unnecessary* permissions and turned up a missing necessary one). One line plus a comment
explaining why it is not redundant with the template's.

That is the only code change in this slice. The device pass found no other defect.

### Security baseline, run for real

| Check | Output |
|---|---|
| Full-history grep for the key **value** (`git log -p --all`) | **0 occurrences** |
| Full-history grep for any secret-shaped assignment (`(x-access-token\|api[_-]?key)…[A-Za-z0-9_-]{16,}`) | **CLEAN — no hits** |
| Working tree, same pattern, over `lib/ test/ android/ ios/` | **CLEAN — no hits** |
| `grep -rn "badCertificateCallback\|usesCleartextTraffic\|print(" lib/` | **CLEAN — no hits** |
| `.gitignore` | covers `.env`, `.env.*`, `*.keystore`, `*.jks`, `key.properties`, `**/android/key.properties` |
| Android permissions | `INTERNET` only, in all three manifests after the fix above |
| iOS ATS | no `NSAppTransportSecurity` / `NSAllowsArbitraryLoads` exception |
| Release path | `debugShowCheckedModeBanner: false`; the log interceptor is behind `kDebugMode` |

The broad `git log -p --all | grep -i "x-access-token\|api.key"` from the skill returns ~60
lines, every one of them a *word*: the header name in a doc, `kApiKeyHeader`, `errorApiKey`,
`--dart-define` instructions, the hooks' own scan patterns. The narrower runs above are the
ones that would catch a leak, and they are empty.

### Screenshots

All fifteen retaken in this slice — the earliest carried a debug ribbon and predated the Top-3
and invite sections. `docs/screenshots/` now holds the coin list, the detail sheet, the
no-website sheet, the full-screen loader, the bottom loader, the error state, the refresh
indicator, search results, the empty search, the Top-3 section with the list scrolled beneath
it, an invite row, an invite in search results, the share sheet, and the tablet in both
orientations. Named `NN-<task>.png` so the README's task table can reference them predictably.

### README

The stub is replaced. Written for a reviewer reading it cold: what it is, run steps that work
from a clean clone in under five minutes with the reviewer's **own** key and an explicit note
on what a missing `--dart-define` looks like (D12), the eight-task table with the screenshot
that proves each one, an architecture diagram with pointers into `docs/`, the four required
decisions one line each, a per-package justification, and a four-line security note.

Two things a reviewer would otherwise file as defects are pre-empted with their reasons: **page
1 showing seven rows** under the Top-3 section (D1, one request per page) and **USDC rendering
as a black circle** (its SVG styles fills through a CSS `<style>` block that
`vector_graphics_compiler` drops — named as an upstream limitation, with the CSS-preprocessing
workaround stated and the reason it was not taken).

One claim in the brief was checked rather than repeated: `sqflite` is **not** pulled in by
`share_plus`. `flutter pub deps` shows the chain is `cached_network_image` →
`flutter_cache_manager` → `sqflite`. The README says so.

### Final gate

`flutter analyze` **0 issues** · `flutter test` **190 passing** · `dart format
--set-exit-if-changed` over all 68 tracked Dart files **clean** · `flutter build ios --debug
--simulator` **succeeds**.

### Addendum — Android release build verified (21:40)

Slice 9 closed with Android listed as the one untested platform: the missing-`INTERNET`
permission fix was correct by construction but unproven, and every device run all day had been
a debug build. Closed at the human's request.

`flutter build apk --release --dart-define=COINRANKING_API_KEY=…` produced a 53.8 MB APK
(all ABIs; `--split-per-abi` would cut it, but no task calls for distribution). Installed on an
API 31 emulator and launched via `am start`.

**The permission fix is confirmed, not assumed: the release APK loads live data.** That is the
whole point of testing this in release — Flutter's template declares `INTERNET` only in the
debug and profile manifests, so this exact build is the one that would have failed before the
fix. Verified on screen against live data:

- Top-3 renders BTC/ETH/USDT; the main list starts at **BNB, rank 4** (D1).
- The invite row is at **row 5** of the ranking (BNB, USDC, XRP, SOL, invite) — D2 holding on a
  second platform.
- Search `bit` returns results with the Top-3 section **hidden** and the invite again at
  **row 5** of the results (task 7's "also appear in search results"), clear button present.
- Market-cap suffixes, signed change pills with arrows, and tree-shaken Material icons all
  survive release compilation.
- `logcat` shows no `AndroidRuntime`/`FATAL` entries; the only app lines are Impeller
  initialising the OpenGLES backend.
- USDC still renders black — the limitation is upstream and platform-independent, as expected.

Screenshots: `docs/screenshots/09-android-release-list.png`, `09-android-release-search.png`.

The APK is debug-signed (`signingConfig = signingConfigs.getByName("debug")`, unchanged from
the template). A real release needs a keystore, which deliberately does not exist in this repo.

**Stop here — Human Gate 2.** Nothing is pushed.
