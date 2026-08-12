# Engineering Standards

The rules this codebase is held to. They are enforced by CI (`.github/workflows/ci.yml`) rather
than by convention, so a change that violates one fails before review.

Related: [PLAN.md](PLAN.md) (requirements and slice order) · [DECISIONS.md](DECISIONS.md) (every
ambiguity and how it was resolved) · [ARCHITECTURE.md](ARCHITECTURE.md) (layer and data-flow
diagrams) · [PROGRESS.md](PROGRESS.md) (what shipped, with verification evidence).

## Stack

| Concern | Choice | Why not the alternative |
|---|---|---|
| Language / SDK | Dart, latest Flutter stable (3.44.5 / Dart 3.12.2) | — |
| State management | `flutter_bloc` + `bloc_concurrency` | Event transformers express the 1s search debounce, pagination drop and stale-request cancellation declaratively. See [D13](DECISIONS.md#d13--state-management-bloc-not-cubit-not-riverpodprovidersetstate) for the full argument, including why not Cubit. |
| HTTP | `dio` | Interceptors give one place for the API-key header, timeouts, and a debug-only redacting logger. |
| Value equality | `equatable` | Bloc states must compare by value or the UI rebuilds on every emit. |
| Rendering coin icons | `flutter_svg` + `cached_network_image` | Coinranking serves a **mix** of SVG and PNG icons ([D5](DECISIONS.md#d5--coin-icons-are-a-mix-of-svg-and-png)); neither package alone covers both. |
| Tests | `flutter_test`, `bloc_test`, `mocktail` | — |
| Lint | `very_good_analysis`, zero tolerance | One rule disabled (`public_member_api_docs`): this is an application, not a published package. |
| Localization | ARB in `lib/l10n/`, English (en) | `required-resource-attributes: true` makes a missing `@description` a build failure. |

No `Either`/`dartz`: repositories throw typed `Failure`s and Blocs catch them
([D10](DECISIONS.md#d10--repositories-throw-typed-failures)).

## Architecture — feature-first, strict layers

```
lib/
├── app/                 MaterialApp, theme, BlocObserver, composition root
├── core/
│   ├── network/         dio client, x-access-token interceptor, sealed Failure, failure mapper
│   ├── utils/           formatters (market cap, price, change), hex colour, JSON helpers
│   └── widgets/         CoinIcon, ErrorRetryView, LoadingIndicator, EmptyView, MaxContentWidth
├── l10n/
└── features/<name>/     coin_list, coin_detail
    ├── data/            dtos, data sources, repository implementations
    ├── domain/          entities, abstract repositories
    └── presentation/    bloc/, composition/, view/, widgets/
```

**Dependency rule: `presentation → domain ← data`.**

- Widgets never import `data/` or `dio`. Blocs depend only on abstract repositories.
- List composition — the top-3 split and invite insertion — is **pure functions** over a sealed
  `ListItem`, never logic inside `build()`. This is the part of the codebase most worth reading:
  `features/coin_list/presentation/composition/`.
- Search debounce is a Bloc `EventTransformer` (`debounce(1s)` piped into `restartable()`), never
  a `Timer` in a widget. There is no `Timer` or `Future.delayed` anywhere in `lib/`.
- Dependencies are constructor-injected from `app.dart`. No service locator.

**Concurrency, stated explicitly because it is subtle:** `bloc_concurrency` transformers are
registered *per event handler*, so a `restartable()` on one event cannot cancel a different
event's in-flight handler. Any handler that awaits therefore captures the list identity
(`mode`, `query`) before awaiting and discards its result if that identity changed. Both the
first-page and next-page handlers do this.

## Commands

```bash
flutter analyze                                    # must be 0 issues
flutter test                                       # must be green before review and before push
dart format --output=none --set-exit-if-changed $(git ls-files '*.dart')
flutter run --dart-define=COINRANKING_API_KEY=$COINRANKING_API_KEY
```

## Testing standard

Tests that assert **behaviour** count; tests that merely execute code do not. Coverage
percentage is secondary to boundary coverage.

- Repositories are mocked with `mocktail` in Bloc tests; `dio` is stubbed in repository tests.
  **No live network in `flutter test`, ever.**
- `bloc_test` asserts full state sequences, not just final states; `seed:` is used for
  pagination cases.
- Timing is controlled with `fake_async`/`clock`. A test that sleeps real time is rejected.
- Fixtures are real captured API payloads in `test/fixtures/`, loaded through a helper — never
  hundred-line JSON strings inline in a test body.
- One behaviour per test, named as a spec: `emits [loading, failure] when the first page fails`.
- **Widget tests are deliberately few** (three UI behaviours plus one composition-root smoke
  test). UI logic worth testing is extracted into pure functions or Bloc transitions, which are
  cheaper to test and fail more precisely. Everything else UI-visual is verified on a device.
- Golden tests are not used.
- Where a test protects a subtle invariant, it is **mutation-checked**: the implementation is
  temporarily broken to confirm the test actually fails. Several tests carry a comment saying
  what must stay true for them to keep testing anything.

## Definition of done

A change is done when: `flutter analyze` is 0 · the relevant tests are green · loading, error and
empty states are handled · every user-visible string is in `app_en.arb` with a description ·
[DECISIONS.md](DECISIONS.md) records any ambiguity that was resolved · commits are conventional,
with tests landing alongside the code they cover.

## Security rules

1. The Coinranking API key exists **only** as `--dart-define=COINRANKING_API_KEY=…` read through
   `String.fromEnvironment`. Never a Dart literal, never a `.env` file, never committed.
   `.gitignore` covers `.env*`, `*.keystore`, `*.jks`, `key.properties`.
2. The debug-only logging interceptor redacts the token header through a unit-tested pure
   function. There is no `print()` in `lib/`.
3. `url_launcher` is reachable only through `parseExternalUrl`, which accepts an absolute
   `http`/`https` URL and nothing else. A URL that fails validation means the link is not
   rendered at all, so an unvalidated string cannot reach the launcher.
4. HTTPS only; no certificate-validation overrides, no cleartext traffic exceptions. `dio` sets
   connect and receive timeouts so the UI cannot hang indefinitely.
5. Every field from the API is parsed defensively — all numerics arrive as strings and most
   fields are nullable. A malformed payload becomes a typed `Failure`, never a crash.
