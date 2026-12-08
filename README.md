# Todo Tasks

A desktop task manager for Windows, built with Flutter. It keeps a day-by-day
list of what you have to do, works entirely offline, and speaks Arabic and
English properly.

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

## Where your tasks live

```
%LOCALAPPDATA%\TodoTasks\
  tasks.json              the current list
  tasks.json.bak          the previous save, used if the current one is damaged
  backups\tasks-*.json    one dated backup a day, the newest ten kept
  exports\tasks-*.json    anything you export from Settings
  settings.json           language, theme, auto-archive
```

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

`test/theme/contrast_test.dart` measures every pair above with the WCAG 2.1
formula and fails below 4.5:1 for text and 3:1 for the focus ring. It also
records three places where the palette as given falls short, so a change is
noticed rather than assumed:

| Pair | Measured | Suggested |
| --- | --- | --- |
| `textMuted` on `surface`, light | 3.10:1 | `#667085` gives 4.97:1 |
| `textMuted` on `surface`, dark | 4.18:1 | `#8B95A5` gives 5.75:1 |
| `warning` on `warningSubtle`, light | 3.38:1 | `#9A6416` gives 4.63:1 |
| `focusRing` on `background`, light | 2.92:1 | `#C2690A` for the ring only |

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
| `file_selector` | The native Save and Open dialogs for JSON export and import. The only plugin. |

## How the code is laid out

```
lib/
  core/     clock, date helpers, Arabic text normalisation, atomic file writes
  data/     task model, queries (views, grouping, counts, search), file store,
            repository with undo, quick-add parser
  state/    settings and the inherited app scope
  theme/    colour tokens (light and dark), typography, ThemeData
  ui/       shell (sidebar, header, quick add, status bar), views, dialogs,
            widgets, keyboard intents and bindings
  l10n/     app_en.arb, app_ar.arb and the generated localisations
test/
  data/     model, queries, parser, store, repository
  ui/       widget tests that pump the real app
windows/    the Windows runner (window title, size, icon, version info)
```

Colours are semantic tokens (`context.colors.primary`, `colors.errorSubtle`,
`colors.focusRing`) defined once in `lib/theme/app_colors.dart`; no widget uses a
raw colour value.

## Tests

```bat
flutter analyze
flutter test
```

125 tests, all green. The data layer is covered end to end: the task model, every view and its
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

## What was not verified

This project was written on Linux, where `flutter build windows` cannot run.
So: the code analyses cleanly and the test suite runs green, but the app was
never executed as a Windows binary and the Windows build was never produced
here. The `windows/` runner is the standard Flutter one with the window title,
size and version information set. The same goes for the installer: Inno Setup was not
available here, so `windows/installer/todo_tasks.iss` and `build_installer.bat`
were written but never compiled. Running `build_windows.bat`, or the
`Windows release` GitHub Actions workflow (which builds on `windows-latest` and
uploads both the runnable folder and the setup.exe), is what turns this into a
program you can install.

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
