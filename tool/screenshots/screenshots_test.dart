import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/theme/app_typography.dart';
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
    ).readAsBytes().then((List<int> bytes) => ByteData.sublistView(
          Uint8List.fromList(bytes),
        )),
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
          locale: locale,
          themeMode: mode,
        );
      }
    }
  });

  tearDownAll(() async {
    for (final harness in harnesses.values) {
      await harness.dispose();
    }
  });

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
