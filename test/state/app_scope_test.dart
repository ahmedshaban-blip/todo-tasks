import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/app/di/app_scope.dart';

import '../helpers.dart';

import 'package:todo_tasks/features/settings/presentation/settings_listenable.dart';

void main() {
  late TestHarness harness;

  setUp(() async {
    harness = await createHarness();
  });

  tearDown(() async {
    await harness.dispose();
  });

  testWidgets(
    'the scope hands the repository, settings, clock and dialogs down',
    (tester) async {
      AppScope? seen;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppScope(
            repository: harness.repo,
            settings: harness.settings,
            settingsChanges: SettingsListenable(harness.settings),
            files: harness.files,
            clock: harness.clock,
            child: Builder(
              builder: (context) {
                seen = AppScope.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(seen, isNotNull);
      expect(seen!.repository, same(harness.repo));
      expect(seen!.settings, same(harness.settings));
      expect(seen!.files, same(harness.files));
      expect(seen!.clock, same(harness.clock));
      expect(seen!.cloud, isNull);
    },
  );

  testWidgets('nothing changed means no rebuild', (tester) async {
    final changes = SettingsListenable(harness.settings);
    final first = AppScope(
      repository: harness.repo,
      settings: harness.settings,
      settingsChanges: changes,
      files: harness.files,
      clock: harness.clock,
      child: const SizedBox.shrink(),
    );
    final second = AppScope(
      repository: harness.repo,
      settings: harness.settings,
      settingsChanges: changes,
      files: harness.files,
      clock: harness.clock,
      child: const SizedBox.shrink(),
    );
    expect(first.updateShouldNotify(second), isFalse);
  });

  testWidgets('a different clock means a rebuild', (tester) async {
    final changes = SettingsListenable(harness.settings);
    final base = AppScope(
      repository: harness.repo,
      settings: harness.settings,
      settingsChanges: changes,
      files: harness.files,
      clock: harness.clock,
      child: const SizedBox.shrink(),
    );
    final other = AppScope(
      repository: harness.repo,
      settings: harness.settings,
      settingsChanges: changes,
      files: harness.files,
      clock: FixedClock(DateTime(2030)),
      child: const SizedBox.shrink(),
    );
    expect(base.updateShouldNotify(other), isTrue);
  });
}
