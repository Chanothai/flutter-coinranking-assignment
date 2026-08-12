# Architecture

Feature-first folders, strict layers, Bloc for state. This document is the map;
[PLAN.md](PLAN.md) holds the slice order and [DECISIONS.md](DECISIONS.md) explains *why* each
rule below exists (`Dn` references point there).

---

## 1. Layers and the dependency rule

**`presentation → domain ← data`.** The domain layer is the hub and depends on nothing. Data
and presentation both depend on it, and never on each other: a widget cannot import `dio` or a
DTO, and a repository implementation cannot import a Bloc.

```mermaid
flowchart TB
  subgraph PRES["presentation"]
    direction TB
    VIEW["CoinListPage · CoinDetailSheet<br/>widgets: CoinRow, ChangeBadge,<br/>TopThreeSection, InviteRow, SearchField"]
    BLOC["CoinListBloc · CoinDetailBloc"]
    COMP["composition — pure functions<br/>splitTopCoins · composeListItems<br/>sealed ListItem"]
  end

  subgraph DOM["domain — depends on nothing"]
    direction TB
    ENT["entities: Coin · CoinDetail"]
    REPO["CoinRepository (abstract)"]
    FAIL["Failure (sealed)"]
  end

  subgraph DATA["data"]
    direction TB
    IMPL["CoinRepositoryImpl"]
    DS["CoinRemoteDataSource"]
    DTOS["CoinDto · CoinDetailDto<br/>defensive parsing"]
    NET["core/network<br/>Dio · AuthInterceptor · failureMapper"]
  end

  VIEW -- "events" --> BLOC
  BLOC -- "state" --> VIEW
  VIEW -. "calls, never inlines" .-> COMP
  BLOC --> REPO
  BLOC --> ENT
  BLOC --> FAIL
  COMP --> ENT
  IMPL -. "implements" .-> REPO
  IMPL --> DS --> DTOS
  DS --> NET
  DTOS -- "toEntity()" --> ENT
  NET -- "throws" --> FAIL

  style DOM fill:#eef7ee,stroke:#4a7,stroke-width:2px
  style PRES fill:#eef2fb,stroke:#47a,stroke-width:2px
  style DATA fill:#fbf1ee,stroke:#a74,stroke-width:2px
```

What each rule buys us:

| Rule | Consequence |
|---|---|
| Blocs depend on `CoinRepository` (abstract) | Bloc tests mock the interface with `mocktail`; no dio, no HTTP in `flutter test` |
| DTOs never leave `data/` | Nullable-string chaos (gotcha #2) is normalized once, at the boundary |
| Composition is a pure function, not `build()` logic | Invite positions and the top-3 split are unit-tested without pumping a widget |
| `Failure` is sealed and lives in `domain` | Both layers speak one error vocabulary; message selection is an exhaustive `switch` |

**Composition root.** `lib/app/app.dart` builds the Dio client, wraps the tree in
`RepositoryProvider<CoinRepository>` and provides `CoinListBloc`. Constructor injection
throughout — no service locator.

---

## 2. Data flow: cold start to first frame

The Top-3 split (D1) happens **in the Bloc**, once, on the first page only. Invite insertion
(D2) happens **in the view**, on every rebuild, via a pure function over the current state.

```mermaid
sequenceDiagram
  autonumber
  participant U as User
  participant V as CoinListPage
  participant B as CoinListBloc
  participant R as CoinRepository
  participant I as CoinRepositoryImpl
  participant A as Coinranking API

  U->>V: opens app
  V->>B: CoinListStarted
  B-->>V: state(status: loading)
  V-->>U: full-screen LoadingIndicator
  B->>R: getCoins(offset: 0, limit: 10)
  R->>I: (interface → impl)
  I->>A: GET /v2/coins?limit=10&offset=0<br/>x-access-token header
  A-->>I: 200 JSON (all numbers as strings)
  I->>I: CoinDto.fromJson → toEntity()<br/>double.tryParse, null-safe
  I-->>B: List&lt;Coin&gt; (10)
  B->>B: splitTopCoins → top 3 / rest 7 (D1)
  B->>B: hasReachedEnd = response.length &lt; limit
  B-->>V: state(success, topCoins: 3, coins: 7)
  V->>V: composeListItems(coins) → List&lt;ListItem&gt; (D2)
  V-->>U: TopThreeSection + list rows
```

On failure, step 8 throws a `Failure` (D4) instead: `Dio` errors are mapped by `failureMapper`
(429 → `RateLimitFailure`, timeouts → `NetworkFailure`, bad payload → `ParsingFailure`), the
Bloc catches it into `state.failure`, and the view swaps to `ErrorRetryView`. Tapping **Try
again** dispatches `CoinListRetried`, which replays the request that failed — the first page in
browse mode, the current query in search mode.

---

## 3. Bloc boundaries and concurrency

One Bloc owns the list (D3). Its state carries `mode: browse | search`, so search results,
pagination, error handling and invite insertion all reuse a single pipeline. Each event gets
the concurrency strategy it needs — this is why one Bloc does not become a compromise.

```mermaid
flowchart LR
  subgraph EV["events"]
    E1["CoinListStarted"]
    E2["CoinListRefreshed"]
    E3["CoinListNextPageRequested"]
    E4["CoinListRetried"]
    E5["CoinListSearchQueryChanged(q)"]
    E6["CoinListSearchCleared"]
  end

  subgraph TR["event transformers"]
    T1["restartable()"]
    T2["droppable()"]
    T3["debounce 1s → restartable()"]
  end

  ST["CoinListState<br/>status · mode · query<br/>topCoins · coins<br/>hasReachedEnd · isLoadingMore<br/>failure · nextPageFailure"]

  E1 --> T1
  E2 --> T1
  E4 --> T1
  E6 --> T1
  E3 --> T2
  E5 --> T3
  T1 --> ST
  T2 --> ST
  T3 --> ST
```

- **`droppable()` on next-page** — a second scroll-to-bottom while a page is in flight is
  discarded, so no duplicate fetch and no duplicated rows (gotcha #8).
- **`debounce(1s) → restartable()` on query changes** — satisfies task 5's 1-second debounce and
  cancels the in-flight request when the user keeps typing. The debounce lives in the Bloc as an
  `EventTransformer`; a `Timer` in a widget would be untestable and is forbidden.
- **Stale-response guard** — the next-page handler captures `(mode, query)` before awaiting and
  drops the result if either changed, so a slow browse page-2 can never append itself onto fresh
  search results (gotcha #7).

Mode transitions:

```mermaid
stateDiagram-v2
  [*] --> Browse
  Browse --> Search: SearchQueryChanged, non-empty, after 1s debounce
  Search --> Search: SearchQueryChanged again — restart, discard in-flight
  Search --> Browse: SearchCleared — immediate, not debounced
  note right of Browse
    Top-3 visible
    pull-to-refresh enabled
    paginates all coins
  end note
  note right of Search
    Top-3 hidden
    pull-to-refresh disabled
    paginates within results
    zero results → empty state, not error
  end note
```

The detail sheet (D8) has its own `CoinDetailBloc`, scoped to the route, fetching
`/v2/coin/:uuid` because `description` and `websiteUrl` are absent from the list payload. It
never shares state with the list, so closing the sheet cannot disturb scroll position or
pagination.

---

## 4. Where top-3 and invite composition happen

This is the assignment's real design test, so it is isolated into two pure functions in
`features/coin_list/presentation/composition/` — no list-shaping logic inside `build()`.

```mermaid
flowchart TB
  API["API page<br/>10 coins"] --> Q{"first page?<br/>mode == browse?"}
  Q -- "yes" --> SPLIT["splitTopCoins()<br/>ranks 1-3 → topCoins<br/>rest 7 → coins"]
  Q -- "no" --> APPEND["append all 10 to coins"]
  SPLIT --> STATE
  APPEND --> STATE

  STATE["CoinListState<br/>topCoins · coins"] --> HDR["TopThreeSection<br/>rendered only when<br/>mode == browse"]
  STATE --> COMPOSE["composeListItems(coins)"]

  COMPOSE --> OUT["List&lt;ListItem&gt;<br/>CoinListItem | InviteListItem"]
  OUT --> LV["ListView.separated<br/>pattern-match per item"]
  HDR --> LV
  TRAIL["bottom loader / end-of-list<br/>rendered as trailers,<br/>outside composeListItems"] --> LV

  style SPLIT fill:#eef7ee,stroke:#4a7
  style COMPOSE fill:#eef7ee,stroke:#4a7
```

`composeListItems` walks the coins and emits an `InviteListItem` whenever the **output** is
about to reach a 1-based position in `{5, 10, 20, 40, 80, 160, …}` (×2 progression, D2):

```
in:  [c1 c2 c3 c4 c5 c6 c7 c8 c9 …]
out:  1  2  3  4  ★  5  6  7  8  9   ★   10  …
      c1 c2 c3 c4 INV c5 c6 c7 c8 c9 INV  c10
      └── row 5 is the invite ──┘   └ row 10 ┘
```

Three properties this layout protects, all unit-tested:

1. Positions are counted over the rendered list, so inserted invites shift coins down — the
   invite genuinely *is* row 5, 10, 20, 40, 80, 160.
2. The Top-3 section is a header, not a list item, so it never shifts those positions.
3. Loading and end-of-list trailers are appended by the `ListView`, outside the pure function,
   so a spinner appearing at the bottom cannot move an invite row.

Because composition takes only `List<Coin>`, it is mode-agnostic: search results get invites for
free (task 7 requires it), and the same test suite covers both modes.

---

## 5. Cross-cutting: network, errors, l10n, responsiveness

```mermaid
flowchart LR
  REQ["repository call"] --> DIO["Dio<br/>baseUrl api.coinranking.com/v2<br/>connect + receive timeout 10s"]
  DIO --> AUTH["AuthInterceptor<br/>x-access-token from<br/>String.fromEnvironment"]
  AUTH --> LOG["LogInterceptor<br/>kDebugMode only<br/>token redacted"]
  LOG --> NETW["HTTPS"]
  NETW --> MAP{"failureMapper"}
  MAP -- "429" --> F1["RateLimitFailure"]
  MAP -- "timeout / no connection" --> F2["NetworkFailure"]
  MAP -- "5xx or status != success" --> F3["ServerFailure"]
  MAP -- "other 4xx" --> F4["ClientFailure"]
  MAP -- "bad shape" --> F5["ParsingFailure"]
  F1 --> UI["ErrorRetryView<br/>localized message + Try again"]
  F2 --> UI
  F3 --> UI
  F4 --> UI
  F5 --> UI
```

- **Secrets.** The key exists only as `--dart-define=COINRANKING_API_KEY=…` read through
  `String.fromEnvironment`. It is never a Dart literal, never written to a file, and the log
  interceptor redacts the header (`security-baseline` M1/M6).
- **Localization.** Every user-visible string is an ARB entry in `lib/l10n/app_en.arb` from
  slice 1 onward, including all failure messages. Widgets read `AppLocalizations.of(context)`;
  Blocs emit `Failure` values, never prose, so the presentation layer owns all wording.
- **Responsiveness** (an evaluation criterion with no task number, gotcha #9). Content width is
  constrained on tablets, the Top-3 section flexes across three cards at any width, rows use
  `Flexible` + ellipsis so text scale 1.3 cannot overflow, and the detail sheet is centred and
  width-limited rather than full-bleed on large screens.

---

## 6. Testing seams the architecture creates

| Seam | Test kind | What it makes cheap |
|---|---|---|
| `CoinRepository` abstract | `bloc_test` + `mocktail` | Every list/search transition without a network |
| `CoinDto.fromJson` | unit, real fixtures | Null and string-typed-number handling at the boundary |
| `failureMapper` | unit | 429 and timeout taxonomy without HTTP |
| `splitTopCoins`, `composeListItems` | unit | Exact invite indices on a 200-item list, both modes |
| Formatters in `core/utils/` | unit | marketCap boundary rounding, e.g. 999.995e9 → `$1.00 trillion` |
| Detail sheet widget | widget (2 of the 3 allowed) | "No description" and the hidden "Read more" |
| `ErrorRetryView` | widget (3 of 3) | Retry re-dispatches the failed event |

Widget tests are deliberately capped at three; everything else UI-visual is verified on a device
per `run-verify-device`. See the matrix in [PLAN.md](PLAN.md#test-matrix-ownership).
