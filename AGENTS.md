# Instructions for AI coding agents

This file is for any agent or developer working on this repository. It states
the rules the project is held to. They are not preferences: the build fails if
the architectural ones are broken.

## Before you change anything

```
flutter pub get
flutter analyze
flutter test
dart run tool/check_architecture.dart
```

All four must be clean before your change and after it. If they were not clean
before, say so and do not treat the existing failures as yours.

## The architecture is checked, not just documented

`tool/check_architecture.dart` enforces:

- the domain layer imports no Flutter, no package, and nothing from its own
  feature's `data/` or `presentation/`;
- `core/`, `theme/` and `shared/` import no feature;
- a feature reaches another feature only through that feature's `domain/` or a
  file ending in `_public.dart`.

Read `docs/ARCHITECTURE.md` before adding a layer, and
`docs/FEATURE_DEVELOPMENT_GUIDE.md` before adding a feature.

## Non-negotiables

- **No hand-written file over 150 code lines.** The only files above that are
  generated (`lib/core/localization/app_localizations*.dart`).
- **One widget per file.**
- **Cubit is the only state management.** No `setState` in `lib/`.
- **Dependencies by constructor.** The `get_it` container is read in
  `app/di/dependency_injection.dart` and nowhere else.
- **Navigation through `AppRouter`.** No widget calls `showDialog`,
  `showModalBottomSheet` or `Navigator.push` directly.
- **Design values from the tokens.** `context.colors`, `AppRadius`,
  `AppSpacing`, `AppSizes`. The only raw colour allowed is `Colors.transparent`.
- **Both languages.** Every user-facing string goes through `l10n`, and a new
  key goes into both `app_en.arb` and `app_ar.arb`.
- **The palette is fixed.** Quvlox v2: one coral action per screen, no
  gradients, no shadows, 16px radius, hairlines.
- **Behaviour and appearance do not change** unless the task says so. The
  screenshot goldens are the proof: they must stay byte-identical for a
  refactor.

## Data and privacy

- Tokens live in the platform's secret store through `TokenStore`. They never
  go into the JSON data file, a log line or an error message.
- No credential, key or token in the repository, in a test, or in a comment.
- The task file format and the settings keys are a compatibility contract with
  what is already installed. Do not change them without a migration.

## Tests

- Preserve existing tests. Do not weaken one to make a change pass.
- A cubit change gets a cubit test; a store change gets a store test; a new
  surface goes into the screenshot harness.
- `test/helpers.dart`'s `createHarness()` is the seam: a temporary folder, a
  fixed clock and a real repository.

## Git

- Small commits with a message that says why, not just what.
- Never force-push, never rewrite history, never delete a branch you did not
  create.
- Before committing: `git checkout -- lib/core/localization/app_localizations.dart`
  and `pubspec.lock` if `flutter gen-l10n` or `pub get` touched them without a
  reason.
