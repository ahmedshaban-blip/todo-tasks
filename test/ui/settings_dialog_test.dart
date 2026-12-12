import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/features/settings/presentation/settings_dialog.dart';

/// Settings on a phone. The dialog has to fit the screen in both directions,
/// and every action in the backup section has to be reachable with a thumb:
/// a row of buttons that runs off the edge is a button nobody can press.
const Size phone = Size(360, 780);

void main() {
  late AppSettings settings;

  /// The framework's own words about the last error, including the widget that
  /// caused it. takeException() only carries the one-line summary, so the
  /// details are kept here to put them in the failure message.
  String? lastErrorDetails;

  setUp(() {
    // Nothing is read or written unless a setting is saved, so a path is all
    // this needs.
    settings = AppSettings(
      store: SettingsStore(dataDir: '/tmp/todo_tasks_settings_dialog_test'),
    );
  });

  Future<void> openSettings(
    WidgetTester tester, {
    required Locale locale,
    required List<String> taps,
  }) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      lastErrorDetails = details.toString();
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          arabic: locale.languageCode == 'ar',
        ),
        locale: locale,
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
                    BackupInfo(
                      path: '/data/backups/todo_tasks-2026-12-07-1010.json',
                      createdAt: DateTime(2026, 12, 7, 10, 10),
                      taskCount: 8,
                      sizeBytes: 4102,
                    ),
                  ],
                  onBackupNow: () => taps.add('backup'),
                  onExport: () => taps.add('export'),
                  onImport: () => taps.add('import'),
                  onRestore: (path) async => taps.add('restore:$path'),
                ),
                child: const Text('open settings'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open settings'));
    await tester.pumpAndSettle();
  }

  /// Nothing painted past either edge, and every action can be pressed.
  Future<void> expectActionsFit(
    WidgetTester tester, {
    required List<String> labels,
    required List<String> taps,
  }) async {
    // An overflow is reported to the test as an exception, so a clean run here
    // is the proof that no row was wider than the dialog.
    final error = tester.takeException();
    if (error != null) {
      fail('$error\n\n${lastErrorDetails ?? "(no details captured)"}');
    }

    for (final label in labels) {
      final finder = find.text(label).first;
      expect(finder, findsOneWidget, reason: '"$label" is missing');
      final rect = tester.getRect(finder);
      expect(
        rect.left,
        greaterThanOrEqualTo(0),
        reason: '"$label" starts off the screen: $rect',
      );
      expect(
        rect.right,
        lessThanOrEqualTo(phone.width),
        reason: '"$label" runs off the screen: $rect',
      );
    }

    for (final label in labels) {
      final finder = find.text(label).first;
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    expect(taps, containsAll(<String>['backup', 'export', 'import']));
    expect(taps.where((t) => t.startsWith('restore:')).length, 1);
  }

  testWidgets('phone, Arabic: the backup section fits and every action works', (
    tester,
  ) async {
    final taps = <String>[];
    await openSettings(tester, locale: const Locale('ar'), taps: taps);

    await expectActionsFit(
      tester,
      labels: const <String>[
        'انسخ الآن',
        'استعادة هذه النسخة',
        'تصدير إلى JSON',
        'استيراد من JSON',
      ],
      taps: taps,
    );
  });

  testWidgets('phone, English: the same section fits the same way', (
    tester,
  ) async {
    final taps = <String>[];
    await openSettings(tester, locale: const Locale('en'), taps: taps);

    await expectActionsFit(
      tester,
      labels: const <String>[
        'Back up now',
        'Restore this backup',
        'Export to JSON',
        'Import from JSON',
      ],
      taps: taps,
    );
  });
}
