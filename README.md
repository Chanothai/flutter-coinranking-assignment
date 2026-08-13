# Coinranking — 7Solutions Mobile Assignment

A Flutter app over the [Coinranking v2 API](https://developers.coinranking.com/api/documentation/coins):
a paginated coin ranking with infinite scroll, a coin-detail bottom sheet, debounced search,
a Top-3 section and an "Invite Friends" row — English-localized, responsive from phone to
tablet. All eight assignment tasks are implemented. State is `flutter_bloc` with
`bloc_concurrency` event transformers; the code is feature-first with strict `presentation →
domain ← data` layering; **190 tests** cover every piece of business logic, and everything
UI-visual was verified by hand on iPhone and iPad simulators and an Android release build
(API 31) against the live API.

<p>
  <img src="docs/screenshots/01-coin-list.png"      width="180" alt="Coin list with Top-3 section and invite row">
  <img src="docs/screenshots/02-detail-sheet.png"   width="180" alt="Coin detail bottom sheet">
  <img src="docs/screenshots/05-search-results.png" width="180" alt="Search results for bit">
  <img src="docs/screenshots/03-error-retry.png"    width="180" alt="Error state with Try again">
</p>

---

## Run it

From a cold clone, under five minutes:

```bash
flutter --version          # 3.44.5 stable / Dart 3.12.2 — this is what it was built against
flutter pub get            # also generates lib/l10n/app_localizations*.dart
flutter run --dart-define=COINRANKING_API_KEY=YOUR_KEY_HERE
```

**You supply your own key.** No key is committed anywhere in this repository, and none is
needed to run the tests. Create a free account at
[account.coinranking.com](https://account.coinranking.com/), copy the key from the dashboard,
and pass it with `--dart-define`. Keeping it in a shell variable avoids pasting it into your
history file:

```bash
export COINRANKING_API_KEY=...            # from the Coinranking dashboard
flutter run --dart-define=COINRANKING_API_KEY=$COINRANKING_API_KEY
```

**If you forget the flag**, you do not get a blank screen or a random failure. The app knows
its key is missing and says so, naming the exact flag:

> API key missing or invalid. Run the app with `--dart-define=COINRANKING_API_KEY=your_key`.

That is deliberate. Coinranking answers an unauthenticated request with **HTTP 200 and real
data** until an anonymous quota trips, and then with HTTP 429 — so a key-less app would
half-work and then claim to be rate-limited. The interceptor rejects the request locally
instead ([D12](docs/DECISIONS.md#d12--a-missing-api-key-fails-fast-as-clientfailure)).

Checks:

```bash
flutter analyze                                                    # 0 issues
flutter test                                                       # 190 passing, no network
dart format --output=none --set-exit-if-changed $(git ls-files '*.dart')
```

CI runs all three on every push (`.github/workflows/ci.yml`).

---

## Task status

All eight tasks are complete. Every screenshot below is a real capture from the iPhone 17
simulator (or iPad Pro 11") running against the live API.

| # | Task | Status | Proof |
|---|---|---|---|
| 1 | Coin list — 10 per request, icon / symbol / marketCap (2dp + suffix) / price / change, infinite scroll | ✅ | [01-coin-list.png](docs/screenshots/01-coin-list.png) · [03-bottom-loader.png](docs/screenshots/03-bottom-loader.png) |
| 2 | Coin detail — icon, name in `coin.color`, symbol, price, marketCap, description; "Read more" only when a website exists, "No description" when it is missing | ✅ | [02-detail-sheet.png](docs/screenshots/02-detail-sheet.png) · [02-detail-no-website.png](docs/screenshots/02-detail-no-website.png) |
| 3 | Loading & error states — full-screen loader, bottom loader, error UI whose retry reloads the failed request | ✅ | [03-loading.png](docs/screenshots/03-loading.png) · [03-bottom-loader.png](docs/screenshots/03-bottom-loader.png) · [03-error-retry.png](docs/screenshots/03-error-retry.png) |
| 4 | Pull to refresh — reloads all coin data | ✅ | [04-pull-to-refresh.png](docs/screenshots/04-pull-to-refresh.png) |
| 5 | Search — fixed bar, name or symbol, 1s debounce, empty state, clear resets, refresh disabled, pagination in results | ✅ | [05-search-results.png](docs/screenshots/05-search-results.png) · [05-search-empty.png](docs/screenshots/05-search-empty.png) |
| 6 | Top 3 section — above the list, excluded from it, hidden while searching | ✅ | [06-top-three-section.png](docs/screenshots/06-top-three-section.png) |
| 7 | Invite Friends — rows 5, 10, 20, 40…, share sheet with `https://www.7solutions.co.th/jobs`, also in search results | ✅ | [07-invite-row.png](docs/screenshots/07-invite-row.png) · [07-invite-in-search.png](docs/screenshots/07-invite-in-search.png) · [07-share-sheet.png](docs/screenshots/07-share-sheet.png) |
| 8 | Internationalization (en) | ✅ | 21 ARB messages in [`lib/l10n/app_en.arb`](lib/l10n/app_en.arb); no raw user-visible string in `lib/` |

Responsiveness — an evaluation criterion rather than a numbered task — is covered too:
content is capped at 640pt and centred on wide screens rather than stretched, in both
orientations: [08-tablet-portrait.png](docs/screenshots/08-tablet-portrait.png) ·
[08-tablet-landscape.png](docs/screenshots/08-tablet-landscape.png).

---

## Two things that look like bugs and are not

Both are visible in the first thirty seconds of using the app, so they are called out here
rather than left to be discovered.

### 1. Page 1 shows seven coins under the Top-3 section, not ten

Task 1 fetches ten coins per request; task 6 lifts ranks 1–3 into their own section. Page 1
therefore contributes **three cards plus seven rows**, and the main list starts at rank 4 —
exactly what design `06-1.png` shows.

The alternative was a second request (`limit=3` for the section, `offset=3` for the list),
which doubles the calls on every load *and* every pull-to-refresh on a rate-limited free tier.
One request per page also means one loading state, one failure state and trivial
end-of-list math. The consequence is that `hasReachedEnd` is computed from the raw API
response length, never from the number of coins on screen — page 1 consumes ten and displays
seven. Full reasoning: [D1](docs/DECISIONS.md#d1--top-3-section-vs-pagination-split-page-1-accept-7).

### 2. USDC renders as a solid black circle

<img src="docs/screenshots/01-coin-list.png" width="180" align="right" alt="USDC row showing a black circle icon">

This is a real, understood upstream limitation, not a rendering accident. Coinranking serves
USDC's icon as an SVG that styles its fills through a CSS `<style>` block. Flutter's
`vector_graphics_compiler` (1.2.6 and 1.3.0) logs `unhandled element <style/>` and drops it,
so every class-based fill collapses to the default black. No `flutter_svg` option changes
this.

The workaround would be to pre-process the fetched SVG bytes — inline the CSS rules onto the
elements before handing them to the parser — which means owning a small CSS parser for one
coin in ten on page 1. That was judged a poor trade for a one-day build and is documented
instead of hidden. Every other icon, SVG and PNG alike, renders correctly.

<br clear="right">

---

## Architecture

Feature-first folders, strict layers, Bloc for state. The dependency rule is
**`presentation → domain ← data`**: the domain layer depends on nothing, and data and
presentation never see each other. A widget cannot import `dio` or a DTO; a repository cannot
import a Bloc.

```mermaid
flowchart LR
  subgraph PRES["presentation"]
    V["CoinListPage · CoinDetailSheet<br/>CoinRow · TopThreeSection · InviteRow"]
    B["CoinListBloc · CoinDetailBloc"]
    C["composition — pure functions<br/>splitTopCoins · composeListItems"]
  end
  subgraph DOM["domain — depends on nothing"]
    E["Coin · CoinDetail · CoinPage"]
    R["CoinRepository (abstract)"]
    F["Failure (sealed)"]
  end
  subgraph DATA["data"]
    I["CoinRepositoryImpl → CoinRemoteDataSource"]
    D["CoinDto · CoinDetailDto<br/>defensive parsing"]
    N["Dio · AuthInterceptor · failureMapper"]
  end
  V <--> B
  V -.-> C
  B --> R & E & F
  C --> E
  I -.implements.-> R
  I --> D --> E
  I --> N --> F
  style DOM fill:#eef7ee,stroke:#4a7
  style PRES fill:#eef2fb,stroke:#47a
  style DATA fill:#fbf1ee,stroke:#a74
```

```
lib/
├── app/                 MaterialApp, theme, BlocObserver, composition root
├── core/
│   ├── network/         dio client · x-access-token interceptor · sealed Failure · failure mapper
│   ├── utils/           market cap / price / change formatters · hex colour · URL validation
│   └── widgets/         CoinIcon · ErrorRetryView · LoadingIndicator · EmptyView · MaxContentWidth
├── l10n/                app_en.arb (generated Dart is gitignored)
└── features/
    ├── coin_list/       data · domain · presentation{bloc, composition, view, widgets}
    └── coin_detail/     data · domain · presentation{bloc, view, widgets}
```

Three things are worth opening first:

- **`features/coin_list/presentation/composition/`** — the Top-3 split and the invite
  insertion are pure functions over a sealed `ListItem`. No list-shaping logic lives in
  `build()`, so the exact invite positions are unit-tested without pumping a widget.
- **`features/coin_list/presentation/bloc/coin_list_bloc.dart`** — search is a *mode* of the
  list Bloc, not a second Bloc, so pagination, error handling, retry and invite composition
  are shared rather than duplicated. The 1-second debounce is an `EventTransformer`
  (`debounce(1s)` piped into `restartable()`); there is no `Timer` or `Future.delayed`
  anywhere in `lib/`.
- **`core/network/`** — one place for the key header, the 10s timeouts, the debug-only
  redacting logger, and the sealed `Failure` taxonomy.

**Concurrency, because it is subtle:** `bloc_concurrency` transformers are registered *per
event handler*, so a `restartable()` on one event cannot cancel a different event's in-flight
handler. Every handler that awaits therefore captures the list identity (`mode`, `query`)
before awaiting and discards its result if that identity changed while it was away.

Deeper reading: **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)** (layer, data-flow, Bloc and
composition diagrams) · **[docs/DECISIONS.md](docs/DECISIONS.md)** (every ambiguity and how it
was resolved) · **[docs/ENGINEERING.md](docs/ENGINEERING.md)** (the standards CI enforces) ·
**[docs/PROGRESS.md](docs/PROGRESS.md)** (what shipped per slice, with device evidence) ·
**[docs/PLAN.md](docs/PLAN.md)** (the plan it was built to).

---

## Decisions

The assignment leaves four genuine ambiguities. Each was settled explicitly before any code
was written, and each is one click away:

| | Ambiguity | Resolution |
|---|---|---|
| [D1](docs/DECISIONS.md#d1--top-3-section-vs-pagination-split-page-1-accept-7) | Top-3 section vs. "10 coins per request" | One request per page; ranks 1–3 lift out of page 1, leaving seven rows. `hasReachedEnd` reads the raw response length. |
| [D2](docs/DECISIONS.md#d2--invite-friends-positions-count-final-rendered-rows) | What "position 5, 10, 20…" counts | 1-based indices in the **rendered** list: the invite *is* row 5. Coins shift down; the Top-3 section is a header and does not count. |
| [D3](docs/DECISIONS.md#d3--search-lives-in-the-coin-list-bloc-as-an-explicit-mode) | Search as a second Bloc or a mode | A `mode: browse \| search` on the one list Bloc, with per-event transformers (`debounce→restartable` for queries, `droppable` for pagination). |
| [D4](docs/DECISIONS.md#d4--error-taxonomy-including-http-429) | What "error" means | A sealed `Failure` taxonomy — network, **429 rate limit**, server, client, parsing, unknown — each with its own localized message and a uniform retry. |

Nine more decisions are recorded the same way, including why full Bloc rather than Cubit
([D13](docs/DECISIONS.md#d13--state-management-bloc-not-cubit-not-riverpodprovidersetstate)),
why the detail screen is a modal sheet
([D8](docs/DECISIONS.md#d8--coin-detail-is-a-modal-bottom-sheet)), and how sub-cent prices are
formatted ([D9](docs/DECISIONS.md#d9--price-formatting-for-sub-cent-coins)).

---

## Dependencies

Nine runtime packages, all mainstream and maintained, each earning its place:

| Package | Why |
|---|---|
| `flutter_bloc` | State management. The assignment's preferred option; see [D13](docs/DECISIONS.md#d13--state-management-bloc-not-cubit-not-riverpodprovidersetstate) for why full Bloc over Cubit. |
| `bloc_concurrency` | `restartable()` / `droppable()` event transformers — the search-cancellation and duplicate-page guarantees, declared instead of hand-rolled. |
| `stream_transform` | `.debounce(1s)`, task 5's debounce requirement, as a transformer rather than a widget `Timer`. |
| `dio` | HTTP with interceptors: one place for the key header, timeouts and a redacting debug log. |
| `equatable` | Value equality for entities and Bloc states, so the UI does not rebuild on every emit. |
| `intl` | Number and currency formatting; pinned to `^0.20.2` by `flutter_localizations`. |
| `flutter_svg` | **Half of Coinranking's icons are SVG** (BTC, ETH, USDT, USDC, XRP) and half are PNG. `cached_network_image` cannot decode SVG, so without this every other row on page 1 would be a broken image ([D5](docs/DECISIONS.md#d5--coin-icons-are-a-mix-of-svg-and-png)). |
| `cached_network_image` | The PNG half, with caching so a scroll back up does not refetch. Neither package covers both formats — hence both. |
| `url_launcher` | "Read more", opened in the external browser after URL validation. |
| `share_plus` | The Invite Friends share sheet, anchored to the tapped row so the iPad popover points at it. |

Dev: `bloc_test`, `mocktail`, `fake_async` (a controllable clock for the debounce tests),
`very_good_analysis`.

One transitive cost worth naming: `cached_network_image` → `flutter_cache_manager` →
**`sqflite`**, so the build pulls in a SQLite plugin for image-cache bookkeeping the app never
queries itself. It is the price of the disk cache; `flutter pub deps` shows the chain.

---

## Testing

**190 tests, all green, no network access in any of them.** Fixtures are real captured API
payloads in `test/fixtures/`; repositories are mocked with `mocktail` in Bloc tests and `dio`
is stubbed in repository tests.

| Where | Count | What it pins |
|---|---|---|
| `core/` — formatters, hex colour, JSON helpers, failure mapper, auth interceptor, URL validation | 86 | The marketCap boundary table (`999.995e9 → $1.00 trillion`, not `$1000.00 billion`), sub-cent prices, `-0.00%` rendering as `+0.00%`, 429 → `RateLimitFailure`, `javascript:` URLs never reaching the launcher |
| `data/` — DTOs and repository | 33 | Every field nullable and every number arriving as a *string* (including `"2.63134453917e-7"`); a malformed entry is dropped without ending pagination |
| Blocs — `CoinListBloc`, `CoinDetailBloc` | 50 | Full state sequences: first page, append, end-of-list, error → retry, refresh replacing rather than appending, three keystrokes producing exactly one request, a superseded search never reaching the screen, a stale page discarded after the mode changed |
| `composition/` — pure functions | 17 | The complete invite position set on a 200-coin list is `[5, 10, 20, 40, 80, 160]`; a 4-coin list gets none; search results get the same positions; the top-3 split leaves the main list starting at rank 4 |
| Widget | 4 | The three required UI behaviours plus one composition-root smoke test |

**Widget tests are deliberately few — three, plus a smoke test.** UI logic worth testing was
extracted into pure functions and Bloc transitions, which fail more precisely and run far
faster than a pumped frame; the budget went there instead. The three that exist are the ones
the assignment names explicitly: "No description" appears when the description is missing,
"Read more" is absent when there is no website, and tapping *Try again* re-dispatches the
failed event to the Bloc. Everything else UI-visual is verified on a device — see the device
log per slice in [docs/PROGRESS.md](docs/PROGRESS.md).

Where a test protects a subtle invariant it was **mutation-checked**: the implementation was
temporarily broken to confirm the test actually fails. Replacing the debounce transformer with
a bare `restartable()` fails three rows; changing the invite progression from `×2` to `+5`
fails four.

---

## Security

The API key exists only as `--dart-define=COINRANKING_API_KEY=…` read through
`String.fromEnvironment` — never a Dart literal, never a file, and `git log -p --all` was
grepped clean of it and of any secret-shaped assignment before submission. All traffic is
HTTPS with explicit 10s connect and receive timeouts (Dio's default is to wait forever); there
is no certificate override and no cleartext exception in the iOS or Android configuration, and
the only Android permission is `INTERNET`. `url_launcher` is reachable solely through
`parseExternalUrl`, which accepts an absolute `http`/`https` URL and nothing else — a URL that
fails validation means the link is not rendered at all. The debug-only log interceptor redacts
the key header through a unit-tested function, and there is no `print()` in `lib/`.

Production next steps that are out of scope for a take-home: R8/obfuscation on the release
build, and certificate pinning if the key ever became user-specific.

---

## Verified on device

Everything below was exercised by hand against the live API on an **iPhone 17 simulator
(iOS 26.5, 402×874)**, an **iPad Pro 11" simulator (834×1194)**, and an **Android emulator
(API 31) running a `--release` build**, with the request log watched throughout. No
`RenderFlex` overflow and no exception was logged in any session.

- Pagination fetched `offset=0,10,20,30,40` **once each**; no duplicate rows.
- Typing `b`,`i`,`t` produced **exactly one** request, `?limit=10&offset=0&search=bit`,
  **1.06s after the last keystroke**.
- Pull-to-refresh re-requested `offset=0` and rebuilt the list; the same gesture while
  searching produced **no indicator and no request**.
- Clearing the search restored the ranking with **zero** requests (the browse list is
  snapshotted on the way into search mode).
- The invite row was **counted**, not eyeballed, at rendered rows 5, 10 and 20 in the ranking
  (and at row 40 in an earlier pass), and at rows 5 and 10 of the `bit` results.
- The share sheet's URL was proven by copying it out of the sheet and pasting it back into the
  app: `https://www.7solutions.co.th/jobs`.
- "Read more" opened **Safari**, not an in-app view.
- Tablet, both orientations: content capped at 640pt and centred rather than stretched; the
  detail sheet is width-constrained and centred; the share sheet is a popover anchored to the
  tapped row. Nothing clipped at the largest iOS text size (~1.35×, above the 1.3 target).

**Android, release build.** `flutter build apk --release` installed on an API 31 emulator and
launched — not a debug run, because the thing most worth proving on Android only fails in
release. Flutter's project template declares `INTERNET` in the *debug and profile* manifests
only, so a release build of an entirely network-backed app would fail every request while debug
worked perfectly; the permission is now declared in `src/main` as well. The release APK loads
live data, so the fix is confirmed rather than assumed. The Top-3 section shows ranks 1–3, the
list starts at rank 4, and the invite row lands at **row 5** in the ranking and again at **row 5
of the `bit` results** with the section correctly hidden.

| Android release — ranking | Android release — search |
|---|---|
| ![](docs/screenshots/09-android-release-list.png) | ![](docs/screenshots/09-android-release-search.png) |

The APK is signed with the debug key: `android/app/build.gradle.kts` still uses the template's
`signingConfig = signingConfigs.getByName("debug")`. Shipping for real would need a release
keystore, which deliberately does not exist in this repo — no keystore, `key.properties`, or
`.env` file is ever created or committed.

---

## Scope, stated honestly

Deliberately not built, so the absences read as choices: golden tests; widget tests beyond the
required three; web and desktop targets; offline caching of API data; any use of the `/history`
endpoint (no task needs a chart); and a second locale — the assignment asks for English, and a
half-translated ARB would be a liability. The structure makes adding one a file drop: no
`Intl.message` calls, no string concatenation around localized fragments, and the one message
carrying runtime data is parameterized.

Known limitation, repeated here so it is not a surprise: **USDC's SVG icon renders black**, for
the upstream reason described [above](#2-usdc-renders-as-a-solid-black-circle).
