# Migration Plan

Target: the feature-based Clean Architecture in `master-prompt-architecture.md`,
applied to the existing app without changing behaviour or appearance.

Companion document: `ARCHITECTURE_AUDIT.md` (findings F1–F15 referenced below).

## Ground rules

1. One phase at a time, each ending with `flutter analyze` clean and
   `flutter test` fully green before the next phase starts.
2. A working build at every phase boundary: CI builds Android and Windows, and
   the APK plus its sha256 goes to the user so he can test.
3. Nothing is deleted until its replacement compiles, its tests pass, and a
   search proves nothing references it.
4. No behaviour change, no visual change, no data-format change, no rename.
5. Small commits with descriptive messages; no history rewriting.

## Decisions taken (with reasons)

| Decision | Choice | Reason |
| --- | --- | --- |
| Routing (F5) | `app/router/app_router.dart` as a typed dialog coordinator; **no `go_router`** | The app has one screen and modal navigation only. There are no routes, deep links or redirects to preserve, so adding a router package would add a dependency and a parallel navigation model for zero behaviour gain. The brief's intent, centralised navigation, is met by moving every `showDialog`/sheet call behind one coordinator. |
| Dependency injection (F4, F5) | Composition root in `app/di/dependency_injection.dart`, provided to the tree by an inherited scope; **no `get_it`** | Everything is already constructor-injected, which the brief prefers. A service locator would let cubits reach into a global registry, which the brief explicitly discourages inside business logic. The root stays a single explicit object graph. |
| HTTP (F7) | `core/network/` wraps the existing `dart:io` transport; **no Dio** | One API, one tested seam (`HttpTransport`). Dio would replace working, tested code without a behavioural need. Timeouts, headers and error mapping move into core. |
| Failures (F6) | `core/result/result.dart` + `core/errors/failures.dart`, adopted where a layer boundary already exists | Adding `Result` to every call would be a rewrite of working code. It is introduced at the boundaries that matter: repository, sync engine, token store. |
| Generated l10n (F10) | Move to `core/localization/`, keep the generator and the committed output | The ARB files are the source of truth; regeneration is `flutter gen-l10n`. The committed output is what makes CI deterministic. |
| Formatting (F15) | One dedicated `dart format` commit in Phase 7 | 128 files change; mixing that with logic changes would make review impossible. |
| `shell` feature (F12) | Move to `app/shell/` | The shell is the app-level coordinator: it composes tasks, settings, sync and auth. The brief allows app-level coordination and forbids a feature importing another feature's presentation. Moving it to `app/` removes 27 cross-feature presentation imports without inventing contracts for coordination that is genuinely app-level. |

## Target tree (only directories with a real purpose)

```
lib/
├── main.dart                       entry point only
├── app/
│   ├── app.dart                    MaterialApp, providers, theme mode
│   ├── router/app_router.dart      every dialog and sheet, one place
│   ├── di/dependency_injection.dart composition root
│   └── shell/                      the shell screen and its widgets
├── core/
│   ├── config/                     app config (cloud base address)
│   ├── constants/                  app constants
│   ├── errors/                     failures.dart, exceptions.dart
│   ├── network/                    api_client.dart (dart:io transport)
│   ├── result/                     result.dart
│   ├── storage/                    app_paths.dart, atomic_file.dart, secure storage
│   ├── services/                   clock, logger, file dialogs
│   ├── utils/                      date, text and bidi helpers
│   ├── extensions/                 small BuildContext/DateTime extensions
│   └── localization/               l10n.dart + generated localizations
├── theme/
│   ├── app_theme.dart              ThemeData assembly only
│   ├── light_theme.dart, dark_theme.dart
│   ├── tokens/                     app_colors, app_palettes, app_typography, app_spacing, app_radius, app_sizes
│   ├── components/                 app_bar, button, input, card, dialog, bottom_sheet themes
│   └── extensions/                 AppColorsContext
├── shared/
│   ├── widgets/{buttons,inputs,feedback,layouts}/
│   ├── models/
│   └── enums/
└── features/
    ├── tasks/{data,domain,presentation}/
    ├── sync/{data,domain,presentation}/
    ├── settings/{data,domain,presentation}/
    └── auth/{data,domain,presentation}/
```

## Phase 1 — Audit (this phase)

Deliverables: `docs/ARCHITECTURE_AUDIT.md`, this plan.
Gate: baseline recorded (analyze clean, 318 tests green), findings evidenced by
file and line. Build at this boundary: 1.0.4+5, already delivered.

## Phase 2 — Foundation

Create the skeleton and move what is pure infrastructure, with no logic change:

1. `app/app.dart` (from `lib/app.dart`), `app/di/dependency_injection.dart`
   (from `core/di/app_scope.dart`), `app/router/app_router.dart` (new, wrapping
   the dialog calls currently scattered in the shell).
2. `core/errors/` (`failures.dart` with the brief's failure kinds,
   `exceptions.dart`), `core/result/result.dart`.
3. `core/network/api_client.dart` from `features/sync/data/http_transport.dart`
   plus a `network_info`/timeout constant; sync keeps its endpoints.
4. `core/storage/` from `core/platform/app_paths.dart` and
   `core/atomic_file.dart`; `core/services/` from `core/clock.dart` and
   `core/platform/file_dialogs.dart`.
5. `core/utils/` from `core/arabic_text.dart`, `core/date_x.dart`;
   `core/constants/` from `core/app_info.dart`; `core/config/` for
   `sync/domain/cloud_config.dart`'s endpoint constant.
6. `core/localization/` from `core/l10n/`.
7. `theme/` from `core/theme/`, split into tokens and component themes so that
   no file exceeds 150 code lines (F8).
8. `shared/widgets/` from `core/widgets/`, grouped by kind (F9).

Gate: analyze clean, 318 tests green, goldens byte-identical (no visual
change). Build + APK at the boundary.

## Phase 3 — Feature migration

One feature per commit, each ending green:

1. **tasks** (largest, leaf in the dependency graph): split
   `data/{datasources,models,repositories}`, `domain/{entities,repositories,usecases}`,
   `presentation/{cubit,screens,widgets}`; give `Task` a Flutter-free entity
   (F1) by moving the colour/icon mapping into presentation; introduce the use
   cases the cubits actually need (`AddTask`, `UpdateTask`, `ToggleTask`,
   `DeleteTask`, `RestoreTask`, `ExportTasks`), not pass-through wrappers.
2. **sync**: remove domain→data (F2) and domain→presentation (F3) by moving the
   API and models into `data/`, keeping `domain` to contracts
   (`CloudGateway`, `TokenStorage`) and the sync engine; map `CloudException`
   to `Failure` at the boundary.
3. **settings**: remove domain→data (F2) by making `AppSettings` a pure
   domain model with a `SettingsRepository` contract; the store becomes
   `data/datasources/settings_store.dart`.
4. **auth**: give it data/domain (F13): a `SignInUseCase` over the sync
   gateway contract, so `auth/presentation` no longer imports `sync/data`.
5. **shell** → `app/shell/` (F12).

Gate after each feature: analyze clean, tests green, goldens unchanged. Build
at the end of the phase.

## Phase 4 — Design system

Extract spacing, radius, sizes and shadows into `theme/tokens/`; move the
component themes into `theme/components/`; replace remaining inline values in
feature widgets with tokens where the value is a system value rather than a
one-off layout choice. `DESIGN_SYSTEM.md` documents the tokens.

Gate: goldens byte-identical.

## Phase 5 — State management and navigation

Standardise cubit state classes (immutable, explicit `status`), move every
dialog/sheet call behind `app/router/app_router.dart`, and verify each flow by
test: add task, edit task, complete, delete + undo, settings, sign-in, palette,
shortcuts.

Gate: analyze clean, tests green (including new flow tests), goldens unchanged.

## Phase 6 — Cleanup

Remove the now-empty `core/di`, `core/l10n`, `core/platform`, `core/widgets`
leftovers; delete dead code proven unused; resolve the duplicate helpers the
audit found; re-check dependency rules with a script.

Gate: dependency-rule script reports zero violations.

## Phase 7 — Validation and documentation

`dart format lib test` (one commit), `flutter analyze`, `flutter test`,
CI build for Android and Windows, and the documentation set:
`ARCHITECTURE.md`, `MIGRATION_REPORT.md`, `DESIGN_SYSTEM.md`,
`FEATURE_DEVELOPMENT_GUIDE.md`, `AGENTS.md`, plus an updated `README.md`.
Architecture guardrails: an `import_lint`-style script in `tool/` run by CI
that fails on domain→data/presentation imports, core→feature imports and
theme→feature imports.

Gate: everything green, docs written, APK and installer delivered with hashes.

## Risk register

| Risk | Mitigation |
| --- | --- |
| A visual change slips in with a widget move | Goldens are byte-compared after every phase |
| A data-format change breaks existing installs | `TaskStore` codec and backup tests are the gate; no schema edits |
| A cubit ends up with a different lifecycle | Tests that pin behaviour before each move; cubits stay constructor-injected |
| Long-lived branch drifts from the delivered build | Each phase is committed to `main` and built in CI |
| Android build regressions | CI builds every push; APK + sha256 per phase |
