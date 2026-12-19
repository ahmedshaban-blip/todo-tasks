# Todo Tasks

A task manager for Windows and Android, built with Flutter. It keeps a
day-by-day list of what you have to do, works offline, and speaks Arabic and
English properly. One codebase: the phone app has the same name, the same icon,
the same account and the same tasks as the Windows one.

## How it is built

Feature-based Clean Architecture: `lib/features/<feature>/{data,domain,presentation}`,
with `app/` for the composition root, the router and the shell, `core/` for
infrastructure, `theme/` for the design system and `shared/` for the widgets
that cross features. Cubit is the only state management, `get_it` builds the
object graph, `go_router` holds the one route the app has, and the dependency
rules are checked by `dart run tool/check_architecture.dart` in CI.

- `docs/ARCHITECTURE.md` — the layers, the dependency rules and where a new
  piece of code belongs.
- `docs/FEATURE_DEVELOPMENT_GUIDE.md` — how to add a feature, step by step.
- `docs/DESIGN_SYSTEM.md` — the palette, the type, the tokens and the rules.
- `docs/ARCHITECTURE_AUDIT.md`, `docs/MIGRATION_PLAN.md`,
  `docs/MIGRATION_REPORT.md` — what the refactor started from, how it was
  planned, and what it changed.
- `AGENTS.md` — the rules for anyone, human or agent, working on the code.

## What it does

- **Five views** in the sidebar, each with a live count: Today, Upcoming,
  Completed, Overdue, Archived.
- **Today** holds anything planned for today plus anything already late.
  **Overdue** shows each late task with how many days late it is, and one button
  moves them all to today. **Upcoming** is grouped by day and you can drag a
  task onto another day.
- **One click opens a task in full**: the whole title and all of its notes are
  readable in the editor, which is where a long task belongs. Clicking the round
  control still just marks the task done, so a click on the title never costs
  you a state change.
- **Four states per task**: not started, in progress, done, cancelled, plus
  priority, tags, a checklist and notes. One click on the round control
  completes a task; every change can be undone with `Ctrl+Z`, including a
  delete.
- **Quick add** reads a whole line: `call the bank tomorrow #money !2` or
  `اتصل بالبنك بكرة #فلوس !2`. Arabic and English dates, priorities and tags are
  recognised and shown as pills under the field before you press Enter.
- **Search** over everything, including the archive, normalising Arabic so that
  `التقرير` finds `التّقرير` and `احمد` finds `أحمد`.
- **Command palette** (`Ctrl+K`) for every action.
- **Archive**: manually, all completed at once, or automatically after a set
  number of days.
- **Local files only**: JSON with atomic writes, a `.bak` of the previous save
  and dated backups, plus JSON export and import.
- **A reminder per task, on Android**: an optional switch inside the editor with
  a day and a time. The permission is asked for when you first turn one on, not
  at launch, and the editor says what will really happen: a refused permission,
  an alarm Android will not fire exactly, or a platform that does not deliver.
  A reminder whose time has passed is never fired late.
- **Repeating tasks**: daily, weekly or monthly, counted from the day the series
  started. Completing one keeps it in Completed and creates the next copy with
  the checklist reset; a monthly task on the 31st lands on the 28th in February
  and back on the 31st in March. Undo takes the copy back with the completion,
  unless you edited that copy.
- **Text shared from another app** becomes a quick add draft: the parser's
  reading is shown and nothing is saved until you press Enter.
- **One home-screen widget** that opens the quick add field. It shows no tasks.
- **Arabic and English** interface, switched live, in light or dark, on one
  palette. Right-to-left mirrors the whole window: sidebar to the right,
  checkboxes to the right, arrows and drag handles flipped.

## Requirements

- Flutter 3.50.2 or newer, with Windows desktop support
  (`flutter config --enable-windows-desktop`).
- Visual Studio 2022 with the **Desktop development with C++** workload
  (this is what compiles the Windows runner). The Flutter docs page
  "Desktop support for Flutter" lists the exact components.
- Windows 10 or 11, 64-bit.

For the Android build, see [Android](#android) below.

## Build the .exe

Double-click `build_windows.bat`. It enables Windows desktop, fetches packages,
runs the analyser and the tests, builds the release, and opens the folder
holding the program.

Or do it by hand:

```bat
flutter config --enable-windows-desktop
flutter pub get
flutter build windows --release
```

The program is at:

```
build\windows\x64\runner\Release\todo_tasks.exe
```

**Copy the whole `Release` folder, not just the exe.** The exe needs the DLLs
and the `data` folder that sit beside it. To give someone the app, zip that
folder; they unzip it and run `todo_tasks.exe`. There is no installer and
nothing is written outside the app's own data folder.

To run it while developing:

```bat
flutter run -d windows
```

## Make an installer

`build_windows.bat` produces a folder. To get a `setup.exe` that installs the
app like any other Windows program:

1. Install [Inno Setup 6](https://jrsoftware.org/isdl.php) once.
2. Run `build_windows.bat` (or `flutter build windows --release`).
3. Run `build_installer.bat`.

The installer lands in `dist\TodoTasks-1.0.0-setup.exe`. It installs per user
into `%LOCALAPPDATA%\Programs\Todo Tasks`, so no administrator prompt, adds a
Start menu entry and an optional desktop shortcut, and registers an uninstaller
in Settings > Apps. The version in the file name comes from `AppVersion` at the
top of `windows\installer\todo_tasks.iss`.

The setup.exe is not code-signed, so the first time it runs Windows SmartScreen
shows "Windows protected your PC": choose **More info** and then **Run anyway**.
Signing it needs a paid certificate (an OV or EV code-signing certificate); an
MSIX package would need the same kind of trusted certificate before Windows
would install it at all, which is why an Inno Setup installer is the route here.

The GitHub Actions workflow builds this for you: it installs Inno Setup on the
runner, compiles the same script, and uploads `todo-tasks-windows-installer`
(the setup.exe) next to `todo-tasks-windows-x64` (the bare folder).

## Android

The same app installs on the phone. It has the same name, the same icon, the
same five views, the same account and the same tasks: sign in on the phone with
the email and password you use on the laptop and the laptop's tasks arrive, and
a change on either side goes to the other through the same Worker.

- **Application id:** `com.ahmedshaban.todotasks`
- **App label:** Todo Tasks
- **minSdk 24, targetSdk 36** (Flutter 3.50's own values; 24 is also what
  `flutter_secure_storage` 11 needs)
- **INTERNET permission**, in the main manifest: without it a release build has
  no network at all while a debug build does, because the Flutter tool adds the
  permission for its own use
- **Icon:** the Windows artwork, `assets/icon/app_icon.png`, cut into the five
  launcher sizes, plus an adaptive icon (Android 8 and newer) whose background
  is the icon's own navy `#121822` and whose foreground is the same artwork, so
  the launcher can mask it to a circle, a squircle or whatever shape the phone
  uses. `tool/make_android_icons.py` regenerates them.

### Build the APK

```bat
flutter build apk --release
```

The file is at `build\app\outputs\flutter-apk\app-release.apk`. With no
`android/key.properties` present that APK is signed with the debug key (see
[Signing](#signing-the-apk) for what that means).

### Install it on the phone

1. Copy the APK to the phone (a download, a cable, or the Actions artifact).
2. Tap it. Android will ask to allow installing from that app the first time:
   **Settings > Apps > Special access > Install unknown apps**, pick the app you
   downloaded it with, and allow it. This is normal for any app that is not from
   the Play Store.
3. Open **Todo Tasks**, open the drawer with the button at the top left, and tap
   **Sign in**. Use the same account as the laptop. The tasks that are on the
   laptop come down on the first sync.

### What the workflow builds

`.github/workflows/android.yml` builds the APK on `ubuntu-latest` with Flutter
3.50.2, the same version the Windows workflow uses. It runs `flutter analyze`
and `flutter test` first, so an APK is only produced from code that passes.

- The APK is uploaded as the artifact **todo-tasks-android-apk**, downloadable
  from the run page. The file inside is named
  `TodoTasks-<version>-release.apk` when it was signed with your keystore and
  `TodoTasks-<version>-debug.apk` when it was not, so the two can never be
  confused.
- The run summary also lists the file size, its SHA-256, and the certificate
  that actually signed it, read back with the Android SDK's own `apksigner`.
- Pushing a tag (`v1.0.0`) also attaches the same APK to that GitHub release.
- It runs when something the Android build depends on changes, or on
  **Run workflow**. That covers `android/`, `lib/`, `test/`, `assets/`,
  `pubspec.yaml`, `pubspec.lock`, `l10n.yaml` and the workflow itself. It does
  not fire for a commit that only touches the Windows runner, the installer or
  the docs. `lib/` and `test/` are in the list on purpose: the Dart code is
  shared with the Windows build, so an APK built from older Dart code would be
  the wrong file to hand over.

### Signing the APK

Android installs an update over an app only when the new APK carries the same
signing key as the installed one. So the key is made **once**, kept, and used
for every build. It is not generated per run: a fresh key each time would make
every APK a different app, and the phone would refuse each update until the old
one was uninstalled.

On a machine with a JDK 17 installed, from the project root:

```bat
tool/make_android_keystore.sh
```

That writes `todo-tasks-release.jks` (keep it, and keep its password somewhere
safe) and prints the two values to add at
`https://github.com/ahmedshaban-blip/todo-tasks/settings/secrets/actions`:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the whole `.jks`, base64-encoded on one line |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password; the workflow uses it for the key too, with the alias fixed at `todo-tasks` |

With both secrets set, the workflow writes `android/key.properties` from them
and the release build is signed with that key. Neither the keystore nor
`key.properties` is ever committed: `android/.gitignore` excludes both.

Without them the workflow still builds an APK, but it is signed with the debug
key. It installs and runs, and it is the honest option when there is no
keystore yet, but it cannot be updated in place: the next release-signed APK
will refuse to install over it, and uninstalling to get past that deletes the
tasks stored on the phone. The artifact's file name says `debug` for exactly
this reason, and the run summary says so too.

### What is different on the phone

- **Where the tasks live:** Android has no `HOME` and no writable working
  directory, so the folder comes from the platform
  (`path_provider`, `getApplicationSupportDirectory()`), which is
  `/data/user/0/com.ahmedshaban.todotasks/files/TodoTasks` on the device. The
  same `tasks.json`, `.bak`, `backups/` and `exports/` sit there as on Windows.
  Windows, macOS and Linux keep the folders they always had.
- **The sign-in tokens:** `flutter_secure_storage`, which on Android is the
  Android Keystore (RSA-OAEP wrapping AES-GCM). The tokens never reach
  `tasks.json`, `settings.json` or the sync state file.
- **Backup is off** (`android:allowBackup="false"`). An Android backup would
  restore the encrypted token store without the Keystore key that decrypts it,
  which fails on the next launch. The tasks themselves are in the account, so a
  new phone gets them back by signing in.
- **The shell:** below 720 logical pixels the sidebar becomes a drawer and the
  header stacks, so the app is usable on a 320 pixel phone as well as a 480 one.
  The sync status chip moves from the sidebar to the header, because the sidebar
  is a drawer on a phone and a status you have to open a drawer to see is not a
  status.
- **Held sideways** a phone is wider than 720 pixels, so the shell uses the wide
  layout with the fixed sidebar. The five views scroll inside it, so a 412 pixel
  tall window does not clip the last one.
- **Keyboard shortcuts** are a desktop thing. On the phone every action has a
  button: the drawer for views, the row menu for the rest.
- **Reminders** are delivered by Android only. The app declares
  `POST_NOTIFICATIONS` (asked for when a reminder is first switched on),
  `RECEIVE_BOOT_COMPLETED` (so a scheduled reminder survives a reboot) and
  `SCHEDULE_EXACT_ALARM` (asked for, and refused exact alarms fall back to an
  approximate alarm the editor warns about). `USE_EXACT_ALARM` is deliberately
  not declared. Windows stores and shows the reminder time but does not
  deliver a notification in this version, and the editor says so.
- **A reminder is per device.** It is a notification this phone scheduled; it
  is not a server push and it does not appear once across all of your devices.
- **Text shared from another app** arrives through `ACTION_SEND` with
  `text/plain` only. No file or image permission is asked for, and
  `ACTION_SEND_MULTIPLE` is not handled.
- **The widget** is a button, not a list: it opens the app with the quick add
  field focused. It reads nothing and syncs nothing.

## Where your tasks live

On Windows:

```
%LOCALAPPDATA%\TodoTasks\
  tasks.json              the current list
  tasks.json.bak          the previous save, used if the current one is damaged
  backups\tasks-*.json    one dated backup a day, the newest ten kept
  exports\tasks-*.json    anything you export from Settings
  settings.json           language, theme, auto-archive
```

On Android the same files sit in the app's own folder, which is

```
/data/user/0/com.ahmedshaban.todotasks/files/TodoTasks/
```

and is not readable by any other app. It is not backed up (see
[Android](#android)); the account is what carries the tasks to a new phone.

If `tasks.json` cannot be read, the app falls back to the `.bak` and then to the
newest dated backup, and tells you which one it used. Settings has
**Back up now**, **Export to JSON**, **Import from JSON** and a list of backups
you can restore.

## Keyboard

| Key | Does |
| --- | --- |
| `Ctrl+N` | New task |
| `Ctrl+F` | Focus search |
| `Ctrl+K` | Command palette |
| `Ctrl+Z` | Undo the last change |
| `Ctrl+,` | Settings |
| `Ctrl+/` | This list |
| `Ctrl+1` … `Ctrl+5` | Today, Upcoming, Completed, Overdue, Archived |
| `Space` or `X` | Complete / un-complete the selected task |
| `Enter` | Open the selected task in full |
| `Del` | Delete the selected task |
| `↑` `↓` or `K` `J` | Move the selection |
| `Esc` | Close a dialog, or clear the search |

Clicking a task opens it in full. Clicking its round control marks it done
without opening anything.

Shortcuts are bound to physical keys, so they keep working when the interface is
Arabic and the keyboard layout changes.

## Colour and contrast

Every colour comes from a token, and the interactive states are part of the
palette rather than an overlay guessed by a widget:

| State | Fill | Label |
| --- | --- | --- |
| Primary button | `primary` | `onPrimary` |
| Primary button, hover | `primaryHover` | `onPrimary` |
| Primary button, pressed | `primaryHover` + `pressedOverlay` | `onPrimary` |
| Sidebar / task row, hover | `hover` | `textPrimary`, `textSecondary` |
| Sidebar / task row, selected | `selected` | `textPrimary` |
| Focus | 1.6px `focusRing` border | unchanged |

`hoverOverlay` and `pressedOverlay` are translucent (a dark wash in light mode, a
light wash in dark mode), so an overlay can never wash a filled button's label
out. Before this, the theme's `hoverColor` was an opaque surface colour, which
turned the dark Add task button almost white on hover while its label stayed
white: 1.1:1.

`test/theme/contrast_test.dart` measures the pairs above with the WCAG 2.1
formula and fails below 4.5:1 for text and 3:1 for the focus ring and for a
state indicator. It checks every text token on all six surfaces (card, subtle
card, canvas, hover row, selected row), the status colours as text on a card and
as a mark on the canvas, and the selected row's ring at the 65% it is actually
painted at.

Four token values were changed to get there, and nothing else:

| Pair | Before | Now |
| --- | --- | --- |
| `textMuted` on the light selected row | 3.98:1 | 4.67:1 (`#5B697D`) |
| `textMuted` on the dark selected row | 3.47:1 | 4.94:1 (`#8694A4`, with `hover` and `selected` a shade darker) |
| `focusRing` at 65% over a selected row, dark | 2.44:1 | 3.58:1 (`#2ED3A0`) |
| `warning` on `warningSubtle`, light | 4.57:1 | unchanged |

One pair is recorded rather than changed: white on the coral call to action is
3.46:1 in light and 2.92:1 in dark. It clears the large-text line and misses
4.5 for body copy, and the fill is the brand's.

## Arabic and right-to-left

- The interface direction comes from the language; the direction of each task's
  own text comes from the text. An Arabic title stays right-to-left in an
  English window, and a Latin title stays left-to-right in an Arabic one, so
  nothing reorders itself when you switch the language.
- Dates are always spelled out: `8 ديسمبر 2026`, `8 December 2026`. Never
  `12/8/2026`, so a day is never read as a month.
- Arabic search ignores diacritics, alef forms, `ة`/`ه` and `ى`/`ي`.
- The bundled font is IBM Plex Sans Arabic (SIL Open Font License, in
  `assets/fonts/OFL.txt`), with a line height of 1.5 for Arabic.

## Dependencies

Kept deliberately small; everything else is Flutter's own SDK.

| Package | Why |
| --- | --- |
| `flutter_localizations`, `intl` | Arabic and English UI strings and number/plural rules. |
| `path` | Joining file paths portably. |
| `file_selector` | The native Save and Open dialogs for JSON export and import. |
| `path_provider` | The app's own writable folder on Android, where a desktop's environment variables do not exist. |
| `flutter_secure_storage` | The platform's secret store for the sign-in tokens: Android Keystore on the phone, Credential Manager on Windows. |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | The phone's own notification service for reminders. No push, no Firebase, no server. The zone is read so a reminder fires at the wall-clock time it was set for. |

## How the code is laid out

```
lib/
  app/      boot, dependency injection, the router, and the shell
  core/     clock, date helpers, Arabic text normalisation, atomic file writes
  features/ one folder per feature, each with domain/, data/ and presentation/:
            tasks (model, recurrence, repository, editor, quick add),
            reminders (the schedule contract, the reconciler, the Android
            implementation), share (the intent contract), settings, sync, auth
  shared/   widgets used by more than one feature
  theme/    colour tokens (light and dark), typography, ThemeData
test/
  data/     model, queries, parser, store, repository
  ui/       widget tests that pump the real app
windows/    the Windows runner (window title, size, icon, version info)
android/    the Android app: application id, label, icon, minSdk/targetSdk,
            the INTERNET permission, and the release signing config
tool/       the two one-off scripts: the launcher icons, and the keystore
```

Colours are semantic tokens (`context.colors.primary`, `colors.errorSubtle`,
`colors.focusRing`) defined once in `lib/theme/app_colors.dart`; no widget uses a
raw colour value.

## Tests

```bat
flutter analyze
flutter test
```

236 tests, all green. The data layer is covered end to end: the task model, every view and its
counting, grouping, days-late, search including Arabic normalisation, the
quick-add parser in both languages, the file store including recovery from a
damaged file, backups, export and import, and the repository's undo, archive,
move-all-overdue, auto-archive and import behaviour. The widget tests pump the
real app at a desktop window size and drive it: the five views and their counts,
switching views, quick add, completing with the mouse and with the keyboard,
search, the command palette, the editor, dark mode, mirroring in Arabic,
that a click opens a task with its whole title and notes readable, that the
round control still only marks done, and that hovering the Add task button keeps its
label at 17:1, and that a cold start shows what an earlier session saved.

The Android tests (`test/android/`) are what says the phone build is the same
app and not a second one:

- `android_paths_test.dart` proves the data folder on Android comes from the
  platform (through `path_provider`'s own platform interface) rather than from
  `HOME`, that a platform which names no folder is an error rather than a guess,
  that the tasks written at that path come back on the next start, and that
  Windows, macOS and Linux keep the folders they already had.
- `android_token_store_test.dart` proves the sign-in is written through
  `flutter_secure_storage`'s platform interface, that a restart reads it back,
  that signing out deletes it, that an unreadable store is not mistaken for
  "nobody signed in", and that no file in the data folder carries a token.
- `android_phone_layout_test.dart` pumps the real app at six Android sizes
  (320x568 to 480x1000), at a 1.3x font scale, with the keyboard up, in Arabic,
  and held sideways, and checks the drawer reaches every view, that a row, its
  round control and the quick-add field are finger-sized, and that nothing
  overflows. It loads the bundled font, because a widget test otherwise measures
  every letter as a square and reports overflows that a real phone does not have.
- `android_sync_flow_test.dart` signs in from the phone drawer, syncs, adds a
  task at phone width and checks it is pushed, shows the laptop's task arriving,
  and checks that being offline keeps the tasks and says so.

## What was not verified

This project was written on Linux. The Windows build was never produced here:
`flutter build windows` cannot run on Linux, so the `windows/` runner is the
standard Flutter one with the window title, size and version information set,
and `windows/installer/todo_tasks.iss` was never compiled.

For Android, the code analyses cleanly and the whole suite runs green, but
nothing Android-specific has been executed:

- The Gradle build itself has not run. `android/` is the Flutter 3.50.2
  template with the application id, label, icons, permissions and signing
  config changed, and its Gradle files (AGP 9.3.1, Kotlin 2.4.20, Gradle 9.5.0,
  compileSdk 36) are the ones `flutter create` writes for that version. A first
  Gradle run can still ask for an SDK component that only shows up when it runs.
- No APK has been built, signed, installed or launched, and nothing has run on a
  phone or an emulator.
- The Android pieces are tested against the plugins' platform interfaces, not
  against a device: the real Keystore and the real app folder have not been
  exercised, only the code paths that talk to them.
- The signing path has not been run end to end. `keytool` was checked to accept
  the command in `tool/make_android_keystore.sh`, and the Gradle signing config
  is the documented one, but no APK has been signed with a keystore and no
  update-over-the-installed-app has been tried.

Nothing about reminders, the share target or the widget has been run either:
the Gradle build, the Kotlin activity, the notification scheduling and the
widget provider are all unexecuted here (no Android SDK, no device). What is
verified is the Dart side: the reconciler, the controller against a fake
scheduler, the share intake against a mocked channel, the quick add draft, and
the Worker's new columns against a real D1 in the Worker tests.

### Testing the Android pieces by hand

On a phone or an emulator, in this order:

1. **Permission refused.** Settings > Apps > Todo Tasks > Notifications: off.
   Turn on a reminder in a task. The editor says notifications are off and the
   reminder will not appear; the time is still saved.
2. **The reminder with the app closed.** Allow notifications, set a reminder two
   minutes ahead, close the app completely. The notification arrives with the
   task's title.
3. **Tapping it.** The app opens on the task, in the view it lives in.
4. **A reboot.** Set a reminder for later, restart the phone without opening the
   app. The reminder still arrives.
5. **Exact alarms refused.** On Android 12+, deny "Alarms & reminders" for the
   app. The editor warns that the reminder may arrive late, and it does.
6. **A share.** From another app, share text to Todo Tasks. The quick add field
   opens with the text as a draft and the parsed date shown; no task exists
   until Enter.
7. **The widget.** Long-press the home screen, add the "Add task" widget, tap
   it. The app opens with the quick add field focused.
8. **Completing a repeating task.** The next copy appears once, in the right
   view, and the completed one stays in Completed.

The `Android APK` workflow is what turns this into a file you can install: it
builds on a machine with the Android SDK, and the run page will show the first
real build. If that build fails, the log names the missing piece.

## Getting it onto GitHub

The repository `ahmedshaban-blip/todo-tasks` exists and is empty. From this
folder:

```bat
git init
git add .
git commit -m "Todo Tasks: Flutter Windows task manager"
git branch -M main
git remote add origin https://github.com/ahmedshaban-blip/todo-tasks.git
git push -u origin main
```

The push is what triggers the Windows build in Actions. On the run page,
`todo-tasks-windows-installer` is the setup.exe to install, and
`todo-tasks-windows-x64` is the bare folder if you would rather not install.

It also triggers the `Android APK` workflow, because `lib/` changed. That one
leaves `todo-tasks-android-apk` on the run, which is the file to put on the
phone. Add the two signing secrets first if you want it signed with your own
key (see [Signing the APK](#signing-the-apk)).

## Upgrading the Worker

The reminder and repeat fields are stored by the Worker, so the Worker goes
first:

1. `cd cloudflare && npm run migrate:remote` (migration `0003`, which only adds
   nullable columns and a defaulted `recurrence`).
2. `npm run deploy`.
3. Then install the new app build on every device.

The other order loses data quietly rather than loudly: a Worker without the
migration drops the new fields on every push, and an app older than this build
does not send them, so a task edited from an old device stores them empty.

## The cloud address

The app talks to the Worker in `cloudflare/` (see that folder's README for the
API and the deploy steps). Its address is not known at build time, so the app
ships with a placeholder and lets the address be set at runtime.

- **Where the default lives:** `lib/cloud/cloud_config.dart`, the single
  constant `kDefaultWorkerUrl`. Replace `YOUR-SUBDOMAIN` with the Cloudflare
  account subdomain that owns the Worker, and every build starts pointing at
  the right place.
- **Where the user sets it:** Settings, the "Cloud" section, the Worker URL
  field. It is saved in `settings.json` beside the other settings and takes
  effect on the next request, no restart.
- The app refuses to send anything to a placeholder address and says so, rather
  than failing with a network error that hides the real cause.

Signing in stores the session tokens in the platform's secure storage
(Windows Credential Manager through `flutter_secure_storage`), never in
`tasks.json`, `settings.json` or the sync state file.
