# Architecture Audit

Audit of the existing Todo Tasks Flutter project against the target
feature-based Clean Architecture, taken before any restructuring work.

- Repository: `ahmedshaban-blip/todo-tasks`
- Commit at audit time: `2cabc0a` (main)
- Toolchain: Flutter 3.50.3 (stable), Dart 3.14.3
- Platforms in the repository: `android/`, `windows/` (no `ios/`, `web/`,
  `linux/`, `macos/`)

## 1. Baseline (measured, not assumed)

| Command | Result |
| --- | --- |
| `flutter --version` | 3.50.3 stable, Dart 3.14.3 |
| `flutter pub get` | resolves cleanly (lockfile committed) |
| `flutter analyze` | **No issues found** (generated `lib/core/l10n/app_localizations*.dart` excluded in `analysis_options.yaml`) |
| `flutter test` | **318 passed, 0 failed**, ~47 s |
| `dart format --output=none --set-exit-if-changed lib test` | **128 of 188 files would change**: the tree is not `dart format` clean |
| `flutter build apk --debug` | not runnable in this environment: `flutter doctor` reports no Android SDK (`✗ Unable to locate Android SDK`). Android and Windows builds are produced by CI (`.github/workflows`), most recently runs 48957985919 and 48957985962 |
| `flutter doctor -v` | Flutter ✓, Chrome ✓; Android SDK ✗ (absent), Linux desktop toolchain ✗ (`clang++` absent), Windows toolchain not applicable on Linux |

There are **no pre-existing failures** in analysis or tests. Anything that
breaks later is a regression introduced by the migration, not a baseline
failure.

Code size: 153 hand-written Dart files, 10,909 code lines under `lib/`
(excluding blank lines and comments), 35 test files, 6,266 lines under `test/`.

## 2. Inventory

### Features (discovered from the code, not invented)

| Feature | Files | Code lines | Layers present |
| --- | --- | --- | --- |
| `tasks` | 48 | 3,983 | data, domain, presentation |
| `shell` | 32 | 2,711 | presentation only |
| `sync` | 24 | 2,172 | data, domain, presentation |
| `settings` | 15 | 1,168 | data, domain, presentation |
| `auth` | 6 | 535 | presentation only |

### Core

| Directory | Files | Contents |
| --- | --- | --- |
| `lib/core/di` | 1 | `app_scope.dart`, an `InheritedWidget` carrying repository, settings, clock, file dialogs, cloud services |
| `lib/core/l10n` | 4 | `l10n.dart` plus generated `app_localizations{,_en,_ar}.dart` |
| `lib/core/platform` | 2 | `app_paths.dart` (path_provider), `file_dialogs.dart` (file_selector) |
| `lib/core/theme` | 5 | `app_colors.dart`, `app_colors_copy.dart`, `app_palettes.dart`, `app_theme.dart`, `app_typography.dart` |
| `lib/core/widgets` | 9 | bidi text, confirm dialog, count badge, dialog frame, empty state, field label, key cap, pill, priority flag |
| `lib/` root | 2 | `main.dart`, `app.dart` |

### Tests

`test/` is organised by kind of test, not by architecture:
`android/`, `cloud/`, `core/`, `cubit/`, `data/`, `state/`, `tasks/`, `theme/`,
`ui/`. There is no `integration_test/` directory.

### Dependencies (pubspec)

Runtime: `flutter`, `flutter_localizations`, `flutter_bloc ^9.1.0`,
`material_ui ^1.1.0`, `intl ^0.20.2`, `path ^1.9.0`, `path_provider ^2.1.6`,
`file_selector ^1.1.0`, `flutter_secure_storage ^11.2.0`.
Dev: `flutter_test`, `flutter_lints ^6.0.0`, `path_provider_platform_interface`,
`plugin_platform_interface`, `flutter_secure_storage_platform_interface`,
`flutter_launcher_icons`, `flutter_native_splash`.

No HTTP package: the cloud client uses `dart:io` `HttpClient` behind the
`HttpTransport` interface.

## 3. What already meets the target

These are real and must be preserved, not redone:

1. **Feature-first layout.** Code already lives under `lib/features/<feature>/`
   with `data`/`domain`/`presentation` inside the three features that have all
   three layers.
2. **Cubit-only state management.** `flutter_bloc` 9.1 is the only state
   mechanism. There are **zero** `setState` calls in `lib/`. Cubits receive
   repositories and services through their constructors.
3. **Repository contracts exist.** `features/tasks/domain/repositories/tasks_repository.dart`
   is a pure contract with `features/tasks/data/task_repository.dart` behind it.
4. **Immutable entities.** `Task`, `ChecklistItem` and friends are immutable
   value objects with `copyWith`.
5. **Theme tokens exist.** `core/theme` holds the palette, typography and the
   component themes; outside `core/theme` there is no raw hex colour anywhere
   (only `Colors.transparent`, which is not a design value).
6. **Full Arabic/English localization** with generated delegates and a
   `dart format`-stable ARB workflow.
7. **Tokens are in secure storage.** `flutter_secure_storage` behind
   `features/sync/data/token_store.dart`; no credential, key or token is
   committed anywhere in the repository.
8. **318 passing tests**, including contrast tests that pin the palette.

## 4. Findings

Severity: **H** blocks the dependency rules in the brief, **M** is structural
debt, **L** is hygiene.

| # | Sev | Finding | Evidence |
| --- | --- | --- | --- |
| F1 | H | Domain depends on Flutter | `settings/domain/app_settings.dart`, `sync/domain/cloud_session.dart`, `tasks/domain/entities/task.dart`, `tasks/domain/entities/checklist_item.dart`, `tasks/domain/repositories/tasks_repository.dart` import `package:material_ui/material_ui.dart` |
| F2 | H | Domain depends on data | `settings/domain/app_settings.dart` → `data/settings_store.dart`; `sync/domain/sync_engine.dart`, `sync_plan.dart`, `cloud_session.dart` → `data/models.dart`, `data/sync_state.dart`, `data/api.dart`, `data/token_store.dart` |
| F3 | H | Domain depends on presentation | `sync/domain/cloud_services.dart` imports `presentation/sync_controller.dart` |
| F4 | H | Core depends on features | `core/di/app_scope.dart` imports `features/sync/domain/cloud_services.dart`, `features/tasks/data/task_repository.dart`, `features/settings/domain/app_settings.dart` |
| F5 | M | No `app/` layer | `main.dart` and `app.dart` sit at `lib/` root; there is no `app/router/`, no `app/di/`. The composition root is `core/di/app_scope.dart` |
| F6 | M | No typed failures or `Result` | The only error type is `sync/data/cloud_error.dart` (`CloudException` with `CloudErrorKind`); 16 `catch` sites across `lib/` handle errors ad hoc, mostly turning them into strings |
| F7 | M | No `core/network` | The HTTP abstraction lives in `features/sync/data/http_transport.dart`; timeouts and headers are configured per call site |
| F8 | M | Theme not split into tokens/components | `core/theme` is five flat files; `app_theme.dart` is 193 code lines, the only hand-written file over the project's 150-line rule, because every component theme is built inline in one function |
| F9 | L | Shared widgets ungrouped | Nine widgets in one flat `core/widgets/`; two duplicate label widgets existed (`FieldLabel` in the editor and `SignInFieldLabel` in auth) and were consolidated into `core/widgets/field_label.dart` in `2cabc0a` |
| F10 | L | Localization path | Generated `app_localizations*.dart` are committed under `core/l10n` and excluded from analysis; the brief's path is `core/localization` |
| F11 | M | Tests not mirrored on the architecture | `test/` is grouped by test kind (`ui/`, `data/`, `cubit/`…), not `features/<feature>/{data,domain,presentation}`; no `integration_test/` |
| F12 | H | Cross-feature coupling | `shell` → `tasks` (18 imports), `sync` (6), `settings` (2), `auth` (1); `settings` → `tasks` (4, including `data/task_store.dart` and `data/task_store_models.dart`), `sync` (7); `sync` → `tasks` (7, including `data/task_store.dart` and `data/task_repository.dart`); `auth` → `sync` (3, including `data/models.dart`) |
| F13 | M | `auth` has no data/domain | Sign-in logic lives in `sync/domain/cloud_session.dart`; `features/auth` is presentation only and reaches into `sync` for its model and services |
| F14 | L | No documentation or guardrails | No `docs/`, no `AGENTS.md`, no architecture tests; the only guardrail is `flutter_lints` plus the rules in `analysis_options.yaml` |
| F15 | L | Formatting drift | `dart format` would rewrite 128 of 188 files |

### Performance review (what was inspected, what was found)

- `const` constructors are used widely; `flutter analyze` reports no
  `prefer_const_constructors` hits because the lint set does not enable them.
- Cubits are provided once at `app.dart` and below; no cubit is recreated per
  frame.
- `TaskRepository` keeps an in-memory list and writes atomically
  (`core/atomic_file.dart`), so list rendering does not hit disk per row.
- One real risk found: `app.dart` rebuilds the whole `MaterialApp` inside a
  `ListenableBuilder` on `AppSettings`, which is correct for theme/locale
  changes but rebuilds the shell on every settings notification. It is
  measured in Phase 7 only if a change is proposed; nothing is claimed here.

## 5. Security review

- Cloud tokens: `flutter_secure_storage` (Android Keystore-backed), never in
  the JSON data file. Good.
- No secrets in the repository: the Worker URL in
  `sync/domain/cloud_config.dart` is a public endpoint, not a credential; there
  is no API key, password or token in source.
- Logging: `avoid_print` is enabled; the transport does not log headers or
  bodies.
- Input validation: sign-in and cloud address parsing validate before sending
  (`CloudConfig.tryParse`), and errors are sanitised into `CloudException`
  kinds rather than raw server text.
- To improve: a single `Failure` vocabulary (F6) so that a presentation layer
  can never render a raw exception, and an explicit rule that tokens are never
  included in error strings.

## 6. Constraints the migration must respect

1. Behaviour and visuals do not change. The Quvlox v2 palette and the 318
   tests are the contract.
2. Data on disk keeps its schema and file names; `TaskStore` JSON, backups and
   the settings file must stay readable by the refactored app.
3. Arabic and English strings keep their keys and wording.
4. No signing key exists: Android stays debug-signed by CI, the Windows
   installer stays unsigned.
5. The app is not renamed.
6. Local Android builds are impossible here (no SDK); every platform build is
   verified in CI.

## 7. Accepted limitations (recorded, not fixed)

- No `ios/`, `web/` or desktop-Linux targets exist, so "verify every target"
  means Android and Windows only.
- The brief's `core/network` (Dio, interceptors) is implemented around the
  existing `dart:io` transport instead of adding Dio: the app has one API and
  one transport seam that is already tested. This is a documented trade-off,
  not an omission.
- `go_router` is not introduced: the app has no named routes. Navigation is
  modal (dialogs and sheets) from a single shell screen. Routing is centralised
  in `app/router/` as a typed dialog coordinator instead, which preserves
  behaviour exactly and satisfies "centralise navigation" without inventing
  routes that do not exist.
