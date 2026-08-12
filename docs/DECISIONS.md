# Decisions

Every ambiguity in the assignment, how it was resolved, and why. Approved at Human Gate 1
(2026-08-12). Decisions are law for the build — contradicting reality requires a new entry
here plus human approval, never a silent drift.

---

## D1 — Top-3 section vs. pagination: split page 1, accept 7

**Ambiguity.** Task 6 moves ranks 1–3 out of the main list, but task 1 fetches 10 coins per
request. Page 1 therefore leaves only 7 coins for the main list.

**Options.** (a) accept 7 on page 1; (b) request the main list at `offset=3`; (c) a separate
`limit=3` request for the section.

**Decision: (a) accept 7.** One request per page (`limit=10`, `offset=0/10/20…`). Page 1's
first three coins render as the Top-3 section; the remaining seven begin the main list.

**Why.** One API call per page means one loading state, one failure state, and trivial
`hasReachedEnd` math (`returned < limit`). Option (c) doubles requests on every load and
refresh — a real risk on the rate-limited free tier (see D4). Design `06-1.png` shows the
main list starting at rank 4, which this satisfies exactly. The visual difference between a
7-item and a 10-item first page is invisible to the user: the list scrolls continuously.

**Consequence.** `hasReachedEnd` is computed from the raw API response length, never from
`state.coins.length`, because page 1 contributes 7 to the main list but consumed 10.

---

## D2 — "Invite Friends" positions count final rendered rows

**Ambiguity.** Task 7 says insert the item "at positions: 5, 10, 20, 40, 80, 160, …". It does
not say whether a position counts previously inserted invite items, nor whether the Top-3
section counts.

**Decision.** Positions are **1-based indices in the final rendered main list**. The invite
item *is* row 5, row 10, row 20, row 40, row 80, row 160 (×2 progression). Coin rows shift
down as invites are inserted. The Top-3 section is a separate header above the list and does
**not** contribute to the count. Invites are inserted in search results as well (task 7
requires it), where there is no Top-3 section.

**Why.** It is the literal reading of "at position N", it is what the reviewer can verify by
counting rows on screen, and it matches design `07-1.png` (four coin rows, then the invite
row). Counting coins only would put the invite on screen rows 5, 11, 22, 44 — positions the
spec never mentions.

**Consequence.** An invite appears only once the list holds at least 5 coins; a shorter list
(a narrow search result) renders no invite. Implemented as the pure function
`composeListItems(List<Coin>) → List<ListItem>` over a sealed `ListItem`, unit-tested for
exact indices on a 200-item list and in search mode. The bottom loading spinner and
end-of-list trailer are rendered outside the composed items so they cannot shift positions.

---

## D3 — Search lives in the coin-list Bloc as an explicit mode

**Ambiguity.** Search (task 5) reuses the list, its pagination, its error UI, and its invite
insertion. It could be a second Bloc or a mode of the existing one.

**Decision.** One `CoinListBloc` whose state carries `mode: browse | search`. A 1-second
debounce + `restartable()` transformer is applied to the `SearchQueryChanged` event **only**;
`NextPageRequested` uses `droppable()`. Clearing search is a separate, non-debounced event.

**Why.** Two Blocs would duplicate the pagination and composition pipeline and require
cross-Bloc coordination for "clear resets to browse" and "disable refresh while searching".
`bloc_concurrency` applies transformers per event handler, so one Bloc can hold both
concurrency strategies without compromise.

**Rules that follow.** While `mode == search`: pull-to-refresh disabled, Top-3 hidden,
pagination works within results, empty results show a dedicated empty state ("No coins
found") and never the error state. Clearing restores browse mode, the Top-3 section, and
refresh.

**Race guard.** A slow browse page-2 response can land after a new search begins. The
next-page handler captures `(mode, query)` before awaiting and returns without emitting if
either has changed.

---

## D4 — Error taxonomy, including HTTP 429

**Decision.** `sealed class Failure implements Exception` with:

| Failure | Raised for |
|---|---|
| `NetworkFailure` | connect/receive timeout, connection error |
| `RateLimitFailure` | **HTTP 429** (Coinranking free tier is rate-limited) |
| `ServerFailure` | 5xx, or HTTP 200 with `status != "success"` |
| `ClientFailure` | other 4xx (401/403 = missing or invalid key) |
| `ParsingFailure` | malformed or unexpected payload shape |
| `UnknownFailure` | anything else |

Repositories **throw** these; Blocs catch and put them in state (D10). Every failure is
retryable and renders the same error UI with a Try again button, per task 3. `RateLimitFailure`
and `ClientFailure` get their own localized messages so a reviewer whose key is missing or
throttled sees why rather than a generic "Something went wrong".

**Why.** The assignment demands a retry that "reloads the failed request", which requires
knowing *which* request failed, not what went wrong — so the taxonomy drives messaging, while
retry behaviour is uniform.

---

## D5 — Coin icons are a mix of SVG and PNG

**Discovery.** In `test/fixtures/coinranking/coins_list.json`, BTC, ETH, USDT, USDC and XRP
have `.svg` icon URLs; BNB, SOL, TRX, HYPE and DOGE have `.png`. `cached_network_image`
cannot decode SVG, so half of every page would render as a broken image.

**Decision.** Add **`flutter_svg`** and a single `CoinIcon` widget that branches on the URL
extension: `SvgPicture.network` for `.svg`, `CachedNetworkImage` otherwise, with a neutral
placeholder for a null URL or a load failure (gotcha #2 — `iconUrl` can be null).

---

## D6 — Change indicator: pill badge with an arrow inside

**Ambiguity.** Task 1 asks for "a red down arrow / green up arrow"; designs `01-1.png` and
`06-1.png` show a coloured pill containing a signed percentage and no arrow.

**Decision.** A pill badge with the arrow icon inside it, satisfying both: `change < 0` → red
pill, downward arrow; `change >= 0` → green pill, upward arrow (the spec's "otherwise" makes
zero green); `change == null` → neutral grey pill with an em dash and no arrow. Always 2
decimals, always signed.

---

## D7 — marketCap formatting and boundary rounding

**Decision.** 2 decimals plus a suffix: `trillion` (≥1e12), `billion` (≥1e9), `million`
(≥1e6). Below 1 million: a plain 2-decimal number with thousands separators and no suffix
(e.g. `$12,345.67`). Null or unparseable: an em dash.

**Boundary rule.** Round to 2 decimals *first*, then promote: `999.995e9` renders as
`$1.00 trillion`, never `$1000.00 billion`. Exhaustively unit-tested at 1e6, 999.994e9,
999.995e9, 1e12, null and `"abc"`.

---

## D8 — Coin detail is a modal bottom sheet

**Ambiguity.** Task 2 says "open details screen"; design `02-1.png` shows a rounded sheet with
a drag handle over a dimmed list.

**Decision.** A modal bottom sheet, since "UI aligns closely with the given design" is an
explicit evaluation criterion. It is still a proper route with its own widget and Bloc, so the
two required detail widget tests are unaffected. On tablets its width is constrained and
centred rather than spanning the full screen.

Detail data comes from `GET /v2/coin/:uuid` because `description` and `websiteUrl` are absent
from the list payload; the sheet has its own loading and error+retry states.

---

## D9 — Price formatting for sub-cent coins

**Decision.** 2 decimals with thousands separators (`$123,405.98`), matching the design. When
`0 < price < 0.01`, show up to 8 decimals with trailing zeros trimmed, so micro-cap coins
render a real value instead of `$0.00`.

---

## D10 — Repositories throw typed failures

**Decision.** Repository methods return plain values and throw `Failure` subtypes; Blocs use
`try`/`catch` and place the failure in state. No `Either`/`dartz` dependency.

**Why.** One less third-party concept for a reviewer to accept, and Dart's sealed classes give
exhaustive `switch` over failures where it matters (message selection) without a functional
wrapper. Repository tests assert the thrown type; Bloc tests stub `thenThrow`.

---

## D11 — Scope boundaries (recorded so absences read as choices, not omissions)

Not built, deliberately: golden tests (1-day mode forbids them), UI-behaviour widget tests
beyond the required three — detail "No description", detail hides "Read more", error retry
reaches the Bloc — with the budget spent on unit and Bloc tests instead (see `test-quality`),
web and desktop targets, offline caching, and any use of the `/history` endpoint (a fixture
exists, but no task requires a chart).

The one `testWidgets` outside that budget is `test/widget_test.dart`, and it is not a UI test:
it pumps `App` to prove the hand-wired composition root resolves end to end (Dio → data source
→ repository → Bloc → page) and requests the first page. Nothing else covers the wiring, and
it opens no socket — without `--dart-define` the interceptor rejects the request locally (D12).

---

## D12 — A missing API key fails fast as `ClientFailure`

*Raised during slice 2 from measured API behaviour; **confirmed by the human 2026-08-12**.*

**Reality check.** D4 assumed a key-less request would come back as 401/403. Measured against
the live API during slice 2, it does not:

| Request | Result |
|---|---|
| no `x-access-token` header at all | HTTP **200** with real data — until the anonymous quota trips, then HTTP **429** |
| `x-access-token:` (empty value) | HTTP **429** `RATE_LIMIT_EXCEEDED` |
| `x-access-token: <invalid>` | HTTP **401** `UNAUTHORIZED` |

So a reviewer who forgets `--dart-define` would get a *sometimes-working* app that randomly
shows "Too many requests" — the worst possible diagnostic.

**Decision.** `AuthInterceptor` checks `String.fromEnvironment('COINRANKING_API_KEY')` and, when
it is empty, rejects the request locally with `ClientFailure` before any network call. D4's
taxonomy is unchanged: `ClientFailure` already covers "401/403 = missing or invalid key", and
its localized message (`errorApiKey`) names the exact `--dart-define` flag to add. An invalid
key produces the same failure by the 401 route, so both cases read identically to the user.

**Why.** Deterministic, offline-testable, and it removes a class of confusing bug reports. The
cost is one extra branch in the interceptor, unit-tested.

---

## D13 — State management: Bloc (not Cubit, not Riverpod/Provider/setState)

The assignment states: *"Preferred: state management with Bloc/Cubit (other approaches
acceptable with justification)."* We took the preferred option, so this entry justifies the
choice **within** that family — specifically why full Bloc rather than the lighter Cubit.

**Decision.** `flutter_bloc` with event-driven `Bloc`s (`CoinListBloc`, `CoinDetailBloc`), plus
`bloc_concurrency` and `stream_transform` for per-event concurrency.

**Why Bloc over Cubit — the deciding factor is task 5.** The assignment requires a 1-second
debounce before the search request fires, pagination *inside* search results, and a guarantee
that a stale in-flight request cannot corrupt fresher results. Bloc expresses all three
declaratively as `EventTransformer`s attached to individual event handlers:

| Event | Transformer | Requirement it satisfies |
|---|---|---|
| `CoinListSearchQueryChanged` | `debounce(1s)` → `restartable()` | Task 5's debounce; cancels the superseded request |
| `CoinListNextPageRequested` | `droppable()` | Infinite scroll fires continuously; duplicate pages must not append (gotcha #8) |
| `CoinListStarted` / `Refreshed` / `Retried` / `SearchCleared` | `restartable()` | A refresh or retry supersedes whatever is in flight |

A Cubit has no event pipeline, so each of those would become hand-rolled state in the class — a
`Timer?` field for the debounce, a `bool isFetching` for the drop, a sequence token for the
restart. `CLAUDE.md` forbids a widget-level `Timer` outright, and hand-rolled equivalents are
exactly the code that silently breaks under a race. Bloc turns three subtle concurrency bugs
into three declarations, each independently testable.

**Why Bloc over Riverpod / Provider / `setState`.** Beyond `CLAUDE.md` mandating it: `bloc_test`
lets us assert **full state sequences** (`[loading, success(7 coins), loadingMore, success(17)]`)
rather than just final values, which is how the pagination, refresh-resets-to-page-1, and
error→retry behaviours are pinned down. The event vocabulary also maps one-to-one onto the
assignment's user actions (`Started`, `Refreshed`, `NextPageRequested`, `Retried`,
`SearchQueryChanged`, `SearchCleared`), so the spec is legible in the Bloc's API. `setState`
would put networking and pagination math in widgets, violating the layer rules and making the
logic untestable without pumping frames.

**Cost, stated honestly.** Bloc is more boilerplate than Cubit: an event class per user action
plus a transformer wiring. For the detail sheet — one fetch, no concurrency — a Cubit would
genuinely have been lighter. We kept `CoinDetailBloc` as a Bloc anyway for consistency (one
mental model, one test style across the app), and the retry event turned out to earn its keep.

**Consequence.** State classes are `Equatable` so rebuilds are driven by value equality; a
`BlocObserver` logs transitions in debug builds only. See
[ARCHITECTURE.md §3](ARCHITECTURE.md#3-bloc-boundaries-and-concurrency) for the event/transformer
diagram and the browse↔search state machine.
