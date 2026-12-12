# Migration Report

What the refactor changed, what it did not, and what is still open. The audit it
started from is `ARCHITECTURE_AUDIT.md`; the plan it followed is
`MIGRATION_PLAN.md`.

## Original architecture

Feature-first folders already existed (`lib/features/<feature>/{data,domain,presentation}`),
Cubit was already the only state mechanism, and the palette was already
centralised. What was wrong was the dependency direction and the edges:

- domain imported Flutter (5 files), data (4 files) and, in one case,
  presentation;
- `core/di` imported features;
- there was no `app/` layer, no typed failures and no `Result`;
- the shell was a feature, with 27 imports into other features' presentation;
- auth had no data or domain layer at all;
- tests were grouped by test kind, not by architecture;
- 128 of 188 files were not `dart format` clean.

## Final architecture

`lib/{app,core,theme,shared,features}` as `ARCHITECTURE.md` describes. The
composition root is `get_it` in `app/di`, the route is `go_router` in
`app/router`, the shell is `app/shell`, and the four features keep their three
layers with the dependency rules enforced by `tool/check_architecture.dart`.

## Migrated features

| Feature | What changed |
| --- | --- |
| tasks | data split into `datasources`, `models`, `repositories`; `pages` became `screens`; domain freed of Flutter (`meta`, a plain Dart change stream, a local list-equality helper); `QuickAddTask` use case took the scheduling rule out of the shell |
| sync | the values the domain needs (synced task, session, sync state, cloud error) became domain entities; `CloudApi` became `domain/repositories/cloud_gateway.dart`; `TokenStore` became `domain/repositories/token_storage.dart`; the file and secret stores moved to `data/datasources`; `CloudSession` is pure Dart with `SessionListenable` as the presentation adapter |
| settings | `AppSettings` is pure Dart with its own `AppLanguage` and `AppThemeMode`; `SettingsRepository` contract, implemented by `SettingsStore`; `AppSettingsFlutter` maps to `Locale` and `ThemeMode`; the stored keys are unchanged |
| auth | gained `domain/entities/sign_in_failure.dart`, `domain/repositories/auth_gateway.dart` and `domain/usecases/sign_in.dart`; the screen no longer imports sync; `SyncAuthGateway` in the composition root does the translation |
| shell | moved from `features/shell` to `app/shell`; every modal entry point now goes through `AppRouter` |

## Files moved and renamed

| From | To |
| --- | --- |
| `lib/app.dart` | `lib/app/app.dart` |
| `lib/core/di/app_scope.dart` | `lib/app/di/app_scope.dart` |
| `lib/core/theme/*` | `lib/theme/tokens/*`, `lib/theme/app_theme.dart`, `lib/theme/{light,dark}_theme.dart` |
| `lib/core/widgets/*` | `lib/shared/widgets/{inputs,feedback,layouts}/*` |
| `lib/core/l10n/*` | `lib/core/localization/*` |
| `lib/core/platform/app_paths.dart` | `lib/core/storage/app_paths.dart` |
| `lib/core/platform/file_dialogs.dart` | `lib/core/services/file_dialogs.dart` |
| `lib/core/clock.dart` | `lib/core/services/clock.dart` |
| `lib/core/atomic_file.dart` | `lib/core/storage/atomic_file.dart` |
| `lib/core/{arabic_text,date_x}.dart` | `lib/core/utils/*` |
| `lib/core/app_info.dart` | `lib/core/constants/app_info.dart` |
| `lib/features/shell/*` | `lib/app/shell/*` |
| `lib/features/sync/data/{cloud_task,cloud_user,cloud_push,cloud_error,cloud_session_models,models}.dart` | `lib/features/sync/domain/entities/*` |
| `lib/features/sync/data/cloud_api.dart` | `lib/features/sync/domain/repositories/cloud_gateway.dart` |
| `lib/features/sync/data/token_store.dart` | `lib/features/sync/domain/repositories/token_storage.dart` + `lib/features/sync/data/datasources/token_store.dart` |
| `lib/features/sync/data/sync_state.dart` | `lib/features/sync/domain/entities/sync_state.dart` + `lib/features/sync/data/datasources/sync_state_store.dart` |
| `lib/features/tasks/data/*` | `lib/features/tasks/data/{datasources,models,repositories}/*` |
| `lib/features/tasks/presentation/pages/*` | `lib/features/tasks/presentation/screens/*` |
| `lib/features/tasks/data/models/task_store_models.dart` (`BackupInfo`, `StoreLoadResult`) | `lib/features/tasks/domain/entities/{backup_info,store_load_result}.dart` |

## Added

New files: `app/router/{app_router,app_routes}.dart`,
`app/di/{dependency_injection,cloud_services,sync_auth_gateway}.dart`,
`core/errors/{exceptions,failures}.dart`, `core/result/result.dart`,
`core/network/{dio_factory,api_client,network_info}.dart`,
`core/network/interceptors/{auth,logging}_interceptor.dart`,
`core/utils/listeners.dart`, `core/utils/list_equals.dart`,
`theme/tokens/{app_radius,app_spacing,app_sizes,app_shadows}.dart`,
`theme/components/{input,button,card,dialog,scrollbar}_theme.dart`,
`shared/widgets/inputs/field_label.dart`,
`features/tasks/domain/usecases/quick_add_task.dart`,
`features/tasks/domain/repositories/task_snapshot_store.dart`,
`features/auth/domain/**`, `features/sync/presentation/sync_public.dart`,
`features/settings/presentation/app_settings_flutter.dart`,
`features/sync/data/cloud_failure.dart`, `tool/check_architecture.dart`,
`docs/*`, `AGENTS.md`.

## Dependencies

Added: `go_router` (routing), `get_it` (composition root), `dio` (HTTP client),
`meta` (pure-Dart annotations for the domain).

Removed: none. No package was replaced or dropped, so no existing behaviour
depends on something that is no longer there.

## Resolved issues

| Audit finding | State |
| --- | --- |
| F1 domain depends on Flutter | closed (meta, plain Dart streams) |
| F2 domain depends on data | closed |
| F3 domain depends on presentation | closed |
| F4 core depends on features | closed (composition root moved to `app/di`) |
| F5 no `app/` layer | closed |
| F6 no typed failures or `Result` | closed (vocabulary, `Result`, `cloudFailure`, `failureFrom`) |
| F7 no `core/network` | closed (Dio client, interceptors, one transport seam) |
| F8 theme not split into tokens/components | closed; no hand-written file is over 150 code lines |
| F9 shared widgets ungrouped, duplicate labels | closed |
| F10 localization path | closed |
| F11 tests not mirrored | partly: `test/app`, `test/core`, `test/theme` added; the rest still grouped by kind (`test/ui`, `test/cloud`, `test/data`, `test/tasks`, `test/state`, `test/android`), which is honest for an app whose tests are mostly flow tests |
| F12 cross-feature coupling | closed; the guardrail reports "Architecture rules hold." |
| F13 auth has no data/domain | closed |
| F14 no documentation or guardrails | closed (`docs/`, `AGENTS.md`, the guardrail in CI) |
| F15 formatting drift | closed (`dart format` over lib, test and tool) |

## Validation

| Check | Result |
| --- | --- |
| `flutter analyze` | clean |
| `flutter test` | 337 passed |
| `dart run tool/check_architecture.dart` | "Architecture rules hold." |
| `dart format --set-exit-if-changed lib test tool` | clean |
| Screenshot goldens | byte-identical through every structural phase; the only intended change was the version string in the settings footer |
| `flutter build apk --release` (CI, Android run 48989692052) | verified on commit 79ec541: analyze clean, 337 tests passed, architecture rules hold, APK built |
| `flutter build windows --release` (CI, run 48989692010) | verified on commit 79ec541: analyze clean, 337 tests passed, the Windows exe and the installer built |
| Runner-only failure found and fixed | the Windows workflow had `continue-on-error: true` on its test step, hiding two tests that assert POSIX paths and fail on a Windows runner; both now normalise the separator and the step gates the build again (2c0e681, 79ec541) |
| `flutter build` locally | not possible: no Android SDK on the build machine, and the Windows target is not available on Linux |

## Known limitations

1. **The build is verified on both targets** as of commit 79ec541 (Android run
   48989692052, Windows run 48989692010), including the test step that used to
   be allowed to fail on Windows.
2. **Signing is still the CI debug key.** The repository workflow supports a
   release keystore through `ANDROID_KEYSTORE_BASE64` and
   `ANDROID_KEYSTORE_PASSWORD`, but the secrets are not set, so each build is
   debug-signed by a key the runner generates and discards. Every install over
   a previous build therefore needs an uninstall first. Setting those two
   secrets once fixes it permanently.
3. **Entities carry their own JSON.** The file format and the wire format share
   a shape, so a separate model layer would map a value to an identical value.
   Recorded as a deliberate trade-off, not an oversight.
4. **The Latin typefaces the brand guide names are not bundled**; the app uses
   IBM Plex Sans Arabic for every role so Arabic and Latin never mix families.
5. **The coral-on-white contrast gap** (3.46:1 light, 2.92:1 dark) is recorded
   in `test/theme/contrast_test.dart` and was not changed: the palette is the
   user's decision.
