# 7Solutions Mobile Assignment — Coinranking App (1-DAY MODE)

Flutter take-home. **Quality over quantity.** One focused day: ship tasks 1–8 with
tests on all business logic, or cut tasks 6→7 late in the day rather than ship
anything untested. Never ship a half-working feature to claim task count.

## Stack (non-negotiable)

- Dart / latest **Flutter stable** (verify `flutter --version` at session start)
- State: **flutter_bloc** + `bloc_concurrency` — no Riverpod/GetX/Provider
- HTTP: `dio` · Equality: `equatable` · Tests: `flutter_test`, `bloc_test`, `mocktail`
- Lint: `very_good_analysis` (zero warnings) · L10n: ARB in `lib/l10n/`, English (en)
- **No hardcoded UI strings** — into ARB from the first slice, not retrofitted.

## Architecture — feature-first, strict layers

```
lib/
├── app/                 # MaterialApp, theme, router, BlocObserver
├── core/
│   ├── network/         # dio + x-access-token interceptor (key via fromEnvironment)
│   ├── utils/           # market_cap_formatter, change_formatter, hex_color
│   └── widgets/         # ErrorRetryView, LoadingIndicator, EmptyView
├── l10n/
└── features/<name>/     # coin_list, coin_detail, coin_search, invite
    ├── data/            # dtos, data_sources, repository_impl
    ├── domain/          # entities, repository interfaces (abstract)
    └── presentation/    # bloc/, view/, widgets/
```

**Dependency rule:** `presentation → domain ← data`. Widgets never import data/ or
dio; Blocs depend on domain interfaces; list composition (top-3 split, invite
insertion, search mode) = **pure functions**, never inline in `build()`.
Search debounce (1s) = **Bloc event transformer (restartable + debounce)**, never
Timer in a widget.

## Commands

```bash
flutter analyze                                   # must be 0 issues
flutter test                                      # green before review & before push
flutter run --dart-define=COINRANKING_API_KEY=$COINRANKING_API_KEY
```

## Hard rules (hooks enforce; do not fight them)

1. NEVER hardcode/commit the API key or write `.env`/keystore files.
2. NEVER `git push --force`, `git commit --no-verify`, `rm -rf`, `reset --hard`.
3. Commit gate (fast mode) = `flutter analyze` 0 issues + staged secret scan.
   `flutter test` must be green **before requesting review and before push** — CI
   enforces it on every push.
4. Conventional commits; 1 slice = 1–3 commits; tests land with their code.
5. Nullable API fields parsed defensively — read `project-gotchas` before any DTO work.

## 1-day workflow

| Slot | Work | Gate |
|---|---|---|
| 0 | Plan mode → docs/PLAN.md + DECISIONS.md (4 ambiguities settled) | **HUMAN GATE 1** |
| 1 | Scaffold + deps + lint + CI + l10n wiring | analyze 0, commit |
| 2 | DTO/repo from real fixtures + formatters + unit tests | tests green |
| 3 | Coin list + infinite scroll + loading/error/retry + bloc_test | runs on emulator |
| 4 | Detail + pull-to-refresh | 3 required widget tests |
| 5 | Search (debounce transformer, pagination, refresh disabled, empty) + bloc_test | biggest slot — protect it |
| 6 | Top-3 + invite composition (sealed ListItem + pure fn) + unit tests | exact positions verified |
| 7 | l10n sweep | no raw strings |
| 8 | **code-critic, single pass, fresh context** | SHIP / FIX-REQUIRED |
| 9 | Fixes → README + screenshots + device script + history secret scan | **HUMAN GATE 2** → push |

**Cut ladder (invoke only if slot 5 hasn't started by mid-afternoon):** drop task 6,
then 7 — document as "deferred by design" in README. Never drop task 8 (cheap) and
never drop tests for shipped code.

## Definition of done (per slice)

analyze 0 · relevant tests green · loading/error/empty handled · strings in ARB ·
DECISIONS.md updated if an ambiguity was resolved. Reduced widget-test set
(exactly 3): detail "No description", detail hides "Read more", error retry → bloc.
Everything else UI-visual is verified manually per `run-verify-device`.
