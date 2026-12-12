# Architecture

Feature-based Clean Architecture, as the project brief defines it. This
document is the map: what each layer is for, which way dependencies point, and
where a new piece of code belongs.

## Structure

```
lib/
├── main.dart                     starts the app: configureDependencies, runApp
├── app/
│   ├── app.dart                  MaterialApp.router, providers, theme mode
│   ├── di/
│   │   ├── dependency_injection.dart   the composition root (get_it)
│   │   ├── app_scope.dart              hands the graph to the widget tree
│   │   ├── cloud_services.dart         the cloud bundle, with its listenable
│   │   └── sync_auth_gateway.dart      sync, seen through auth's contract
│   ├── router/
│   │   ├── app_router.dart       the one route, and every modal entry point
│   │   └── app_routes.dart       the route names
│   └── shell/                    the shell screen and its widgets
├── core/
│   ├── errors/                   AppException family, Failure family, failureFrom
│   ├── result/                   Result<T> with Ok and Err
│   ├── network/                  DioFactory, HttpTransport, interceptors
│   ├── storage/                  app paths, atomic file writes
│   ├── services/                 clock, file dialogs
│   ├── constants/                app info
│   ├── localization/             l10n.dart and the generated strings
│   └── utils/                    dates, Arabic text, bidi, list equality, listeners
├── theme/                        tokens and component themes (see DESIGN_SYSTEM.md)
├── shared/
│   └── widgets/{inputs,feedback,layouts}/
└── features/
    ├── tasks/{data,domain,presentation}/
    ├── sync/{data,domain,presentation}/
    ├── settings/{data,domain,presentation}/
    └── auth/{data,domain,presentation}/
```

## The layers

**Domain** — entities, repository contracts and use cases. Pure Dart: it
imports no Flutter, no package with a framework in it, and nothing from its own
feature's data or presentation layers. It may import `core/` (errors, result,
utils) and, when a feature genuinely needs another feature's vocabulary, that
feature's domain.

**Data** — data sources (files, the platform's secret store), models, and
repository implementations. It maps between wire and file shapes and the domain
entities, and it turns infrastructure exceptions into `Failure`s.

**Presentation** — screens, widgets and cubits. It reads through the domain
contracts and never touches a file, a socket or a store. A widget holds no
business rule: the quick-add scheduling rule moved out of the shell into a use
case for exactly that reason.

**App** — the composition root and the shell. It is the one place that is
allowed to know every feature, because it is what wires them together.

**Core, theme, shared** — infrastructure, the design system and components that
genuinely cross features. None of the three imports a feature.

## Dependency rules

```
presentation → domain → (core contracts)
data         → domain, core
app          → everything (composition and coordination)
core, theme, shared → nothing from features
feature A → feature B only through B's domain, or through B's *_public.dart
```

These are checked, not just described: `dart run tool/check_architecture.dart`
fails on a violation, and both CI workflows run it before they build.

## State management

`flutter_bloc` cubits, one per screen area. States are immutable; the task list
uses a sealed `TasksState` with loading and ready, and the smaller cubits use a
single class with `copyWith`. Cubits take their dependencies through their
constructors and emit new state; widgets read state and call methods.

`TasksCubit` listens to `TasksRepository.changes`, a plain Dart stream, and
re-emits one state per change, so a screen rebuilds from one value instead of
from a listener callback that reads six getters.

## Dependency injection

`app/di/dependency_injection.dart` registers the graph in the brief's order:
infrastructure, storage, data sources, repositories, services and the cubit
factories, using `get_it` (`registerLazySingleton` for services and stores,
`registerFactory` for the cubit). `configureDependencies()` builds the graph,
does the startup work that needs to happen before the first frame (load the
settings, restore the session, load the tasks, run the archive rule) and hands
the tree an `AppDependencies` bundle.

Nothing below `main` reads the container: the bundle travels by constructor and
by `AppScope`, which keeps cubits and use cases testable without a locator.

## Navigation

`go_router`, with one route: `/`, the shell. The app is a single screen, so
every other surface is a modal over it, and each of those entry points is a
method on `AppRouter` (task editor, settings, command palette, shortcuts, sign
in). A widget never calls `showDialog` or `Navigator.push` directly.

## Error handling

Infrastructure throws `AppException`s. Data sources and repositories turn them
into `Failure`s (`core/errors/failures.dart`): network, server, authentication,
authorization, validation, cache, timeout, unexpected. Presentation receives a
`Failure` or a use-case outcome and renders a localised sentence; it never sees
a raw exception and never shows a server's own text.

`Result<T>` exists for the calls where a caller has to decide what went wrong.
It is used where that decision matters, not everywhere.

## Testing

```
test/
├── app/          the router
├── core/         result, failures, network interceptors
├── data/         stores, codecs, settings
├── cloud/        the sync API, session and engine (with a fake transport)
├── tasks/        cubits and use cases
├── state/        the app scope
├── theme/        the palette and the contrast rules
├── ui/           the flows, in a real widget tree
└── android/      the phone layout and the platform seams
```

337 tests. They run on every push, and the screenshot harness
(`tool/screenshots/`) renders every surface in both themes and both languages
so a visual change is caught by a byte comparison rather than by an eye.

## What the architecture does not do

- There is no `ios/`, `web/` or Linux desktop target.
- The domain entities carry their own JSON, because the file format and the
  wire format are the same shape; a separate DTO layer would be a mapping with
  nothing to map.
- `app/shell` is app-level rather than a feature, because it composes four
  features and a feature may not import another's presentation.
