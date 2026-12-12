# Feature Development Guide

How to add a feature to this app without breaking its shape. The rules are
enforced by `tool/check_architecture.dart`, which runs in CI, so a violation
fails the build rather than waiting for a review.

## 1. Decide whether it is a feature

A feature is a unit of work the user recognises: tasks, sync, settings, auth.
The shell is not a feature: it composes features, so it lives in `app/shell`.

If the thing you are adding is a widget two features already use, it belongs in
`shared/widgets/`. If it is infrastructure (a file, a clock, an HTTP client), it
belongs in `core/`.

## 2. Create the folders the feature actually needs

```
lib/features/<feature>/
├── data/
│   ├── datasources/     files, the platform's stores, the API
│   ├── models/          the shapes on disk and on the wire
│   └── repositories/    the implementation of the domain contract
├── domain/
│   ├── entities/        immutable values, pure Dart
│   ├── repositories/    contracts: what the feature can do
│   └── usecases/        one operation each, where a rule lives
└── presentation/
    ├── cubit/           state and the methods that change it
    ├── screens/         a screen, if the feature has one
    └── widgets/         the pieces, one widget per file
```

Do not create a folder with nothing in it. A feature with no data layer (auth,
for instance) does not get one until it has something to store.

## 3. Write the domain first

```dart
// domain/entities/thing.dart
import 'package:meta/meta.dart';

@immutable
class Thing {
  const Thing({required this.id, required this.name});
  final String id;
  final String name;
}

// domain/repositories/things_repository.dart
abstract class ThingsRepository {
  Future<List<Thing>> all();
  Future<Thing> add({required String name});
}

// domain/usecases/add_thing.dart
class AddThing {
  const AddThing(this._repository);
  final ThingsRepository _repository;

  Future<Thing?> call(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return Future<Thing?>.value();
    return _repository.add(name: trimmed);
  }
}
```

The domain imports no Flutter and nothing from `data/` or `presentation/`. Use
`@immutable` from `meta`, not from `flutter/foundation.dart`.

Put a rule in a use case when it is a rule: validation, a default, a decision
that two operations have to agree on. Do not wrap every repository method in a
pass-through use case; the contract is already the domain's public surface.

## 4. Implement the data layer

```dart
class ThingsRepositoryImpl implements ThingsRepository {
  ThingsRepositoryImpl(this._store);
  final ThingsStore _store;

  @override
  Future<List<Thing>> all() async {
    try {
      return await _store.read();
    } on FileSystemException catch (error) {
      throw CacheException(error.message);   // or return a Failure
    }
  }
}
```

Data sources throw `AppException`s; repositories turn them into `Failure`s with
`failureFrom`. Nothing above the data layer sees a raw exception.

## 5. Presentation

```dart
class ThingsCubit extends Cubit<ThingsState> {
  ThingsCubit(this._all, this._add) : super(const ThingsLoading()) { load(); }
  final AllThings _all;
  final AddThing _add;
  // ...
}
```

- Immutable state, one class with `copyWith` or a sealed hierarchy if the
  states are genuinely different shapes.
- Dependencies through the constructor.
- Cancel subscriptions and close controllers in `close()`.
- No `setState`, no business logic in a widget, no `BuildContext` in a cubit.

## 6. Register it

In `app/di/dependency_injection.dart`, in the brief's order:

```dart
getIt
  ..registerLazySingleton<ThingsStore>(() => ThingsStore(getIt<AppPaths>()))
  ..registerLazySingleton<ThingsRepository>(() => ThingsRepositoryImpl(getIt()))
  ..registerFactory<AllThings>(() => AllThings(getIt()))
  ..registerFactory<AddThing>(() => AddThing(getIt()))
  ..registerFactory<ThingsCubit>(() => ThingsCubit(getIt(), getIt()));
```

Add the cubit to `AppDependencies` only if the widget tree provides it at the
root, the way `TasksCubit` is.

## 7. Add the surface to the router

If the feature opens a screen, sheet or dialog, add a method to `AppRouter` and
call that method. A widget never calls `showDialog` or `Navigator.push` itself.

## 8. Test it

```
test/features/<feature>/
├── domain/          use cases, pure logic
├── data/            mapping and the store
└── presentation/    the cubit's transitions
```

- `test/helpers.dart` has `createHarness()`: a temporary data folder, a fixed
  clock, a real repository and a fake file dialog. Use it rather than mocking
  the world.
- Cubit transitions: assert the emitted states, not the internals.
- A surface a person sees goes into `tool/screenshots/screenshots_test.dart` so
  it is rendered in both themes and both languages, and a visual change shows
  up as a golden diff.

## 9. Before you push

```
dart format lib test
flutter analyze
flutter test
dart run tool/check_architecture.dart
```

All four are clean on `main`. If one of them is not, the change is not ready.

## Rules that are not negotiable

- A hand-written file stays under 150 code lines.
- One widget per file.
- Cubit is the only state management.
- Arabic and English both work, and a new string goes in both ARB files.
- Colours come from `context.colors`, sizes from the tokens, never a literal
  that duplicates a token.
