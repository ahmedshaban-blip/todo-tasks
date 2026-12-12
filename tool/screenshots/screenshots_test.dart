import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/theme/tokens/app_typography.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/tasks/data/models/task_store_models.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_dialog.dart';
import 'package:todo_tasks/app/shell/presentation/command_palette.dart';
import 'package:todo_tasks/app/shell/presentation/shortcuts_dialog.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_dialog.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import '../../test/helpers.dart';

/// Renders the real app in each theme and language and writes it out as a PNG
/// under tool/screenshots/goldens. Run it on its own:
///
///   flutter test tool/screenshots --update-goldens
///
/// It is a tool, not a test: the goldens are the brand review, so they are
/// written rather than compared.
Future<void> _loadAppFont() async {
  // The icon font lives in the Flutter SDK, not in the app, so a headless
  // render draws empty boxes for every icon unless it is loaded here too.
  final icons = FontLoader('MaterialIcons');
  icons.addFont(
    File(
      '${Platform.environment['FLUTTER_ROOT'] ?? ''}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytes().then(
      (List<int> bytes) => ByteData.sublistView(Uint8List.fromList(bytes)),
    ),
  );
  await icons.load();
  final loader = FontLoader(AppTypography.fontFamily);
  for (final weight in <String>['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(
      rootBundle.load('assets/fonts/IBMPlexSansArabic-$weight.ttf'),
    );
  }
  await loader.load();
}

const List<Locale> _locales = <Locale>[Locale('en'), Locale('ar')];
const List<ThemeMode> _modes = <ThemeMode>[ThemeMode.light, ThemeMode.dark];

String _name(ThemeMode mode, Locale locale) =>
    'brand_${mode.name}_${locale.languageCode}';

final List<Task> _tasks = <Task>[
  makeTask(
    id: 'a',
    title: 'Review the design',
    scheduled: DateTime(2026, 12, 8),
    status: TaskStatus.done,
    completedAt: DateTime(2026, 12, 8, 10),
    sortIndex: 1,
  ),
  makeTask(
    id: 'b',
    title: 'Push the update',
    scheduled: DateTime(2026, 12, 8),
    status: TaskStatus.done,
    completedAt: DateTime(2026, 12, 8, 11),
    sortIndex: 2,
  ),
  makeTask(
    id: 'c',
    title: 'Reply to the comments',
    scheduled: DateTime(2026, 12, 8),
    sortIndex: 3,
  ),
  makeTask(
    id: 'd',
    title: 'Prepare the screenshots',
    scheduled: DateTime(2026, 12, 8),
    due: DateTime(2026, 12, 9),
    priority: TaskPriority.high,
    tags: <String>['release'],
    sortIndex: 4,
  ),
];

void main() {
  final Map<String, TestHarness> harnesses = <String, TestHarness>{};

  setUpAll(() async {
    await _loadAppFont();
    for (final mode in _modes) {
      for (final locale in _locales) {
        harnesses[_name(mode, locale)] = await createHarness(
          tasks: _tasks,
          language: locale.languageCode == 'ar'
              ? AppLanguage.arabic
              : AppLanguage.english,
          themeMode: mode == ThemeMode.dark
              ? AppThemeMode.dark
              : AppThemeMode.light,
        );
      }
    }
  });

  tearDownAll(() async {
    for (final harness in harnesses.values) {
      await harness.dispose();
    }
  });

  settingsShots();
  dialogShots();

  for (final mode in _modes) {
    for (final locale in _locales) {
      final name = _name(mode, locale);
      testWidgets('screenshot $name', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(824, 1830);
        tester.view.devicePixelRatio = 2;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(harnesses[name]!.app);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });
    }
  }
}

/// The settings sheet, on its own: the user's report was that it was still on
/// the old design, so it gets its own picture rather than being trusted.
void settingsShots() {
  for (final mode in _modes) {
    final name = 'brand_settings_${mode.name}';
    testWidgets('screenshot $name', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final settings = AppSettings(
        store: SettingsStore(dataDir: '/tmp/todo_tasks_screenshots'),
        themeMode: mode == ThemeMode.dark
            ? AppThemeMode.dark
            : AppThemeMode.light,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            brightness: mode == ThemeMode.dark
                ? Brightness.dark
                : Brightness.light,
            arabic: false,
          ),
          locale: const Locale('en'),
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showSettingsDialog(
                    context,
                    settings: settings,
                    dataDir: '/data/user/0/com.ahmedshaban.todotasks/files',
                    loadBackups: () async => <BackupInfo>[
                      BackupInfo(
                        path: '/data/backups/todo_tasks-2026-12-08-1945.json',
                        createdAt: DateTime(2026, 12, 8, 19, 45),
                        taskCount: 10,
                        sizeBytes: 4821,
                      ),
                    ],
                    onBackupNow: () async {},
                    onRestore: (String path) async {},
                    onExport: () async {},
                    onImport: () async {},
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }
}

/// The three surfaces that share the dialog frame but were never rendered:
/// the task editor, the command palette and the shortcuts sheet.
void dialogShots() {
  for (final mode in _modes) {
    final brightness = mode == ThemeMode.dark
        ? Brightness.dark
        : Brightness.light;

    testWidgets('screenshot brand_editor_${mode.name}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(brightness: brightness, arabic: false),
          locale: const Locale('en'),
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: TaskEditorDialog(
              today: DateTime(2026, 12, 8),
              task: makeTask(
                id: 'e1',
                title: 'Prepare the screenshots',
                notes: 'Light and dark, Arabic and English.',
                scheduled: DateTime(2026, 12, 8),
                due: DateTime(2026, 12, 9),
                priority: TaskPriority.high,
                tags: <String>['release'],
                checklist: const <ChecklistItem>[
                  ChecklistItem(id: 'c1', text: 'Phone frames', done: true),
                  ChecklistItem(id: 'c2', text: 'Store copy', done: false),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/brand_editor_${mode.name}.png'),
      );
    });

    testWidgets('screenshot brand_palette_${mode.name}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(brightness: brightness, arabic: false),
          locale: const Locale('en'),
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showCommandPalette(
                    context,
                    commands: <PaletteCommand>[
                      const PaletteCommand(
                        id: 'new',
                        label: 'New task',
                        icon: Icons.add_task,
                        shortcut: 'Ctrl+N',
                      ),
                      const PaletteCommand(
                        id: 'today',
                        label: 'Go to Today',
                        icon: Icons.today_outlined,
                      ),
                      const PaletteCommand(
                        id: 'theme',
                        label: 'Toggle theme',
                        icon: Icons.contrast,
                      ),
                    ],
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/brand_palette_${mode.name}.png'),
      );
    });

    testWidgets('screenshot brand_shortcuts_${mode.name}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(brightness: brightness, arabic: false),
          locale: const Locale('en'),
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showShortcutsDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/brand_shortcuts_${mode.name}.png'),
      );
    });
  }
}
