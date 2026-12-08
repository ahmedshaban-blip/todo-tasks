import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/cloud/cloud_config.dart';
import 'package:todo_tasks/cloud/models.dart';
import 'package:todo_tasks/data/task.dart';

import 'fakes.dart';

/// The two things a mistake here would cost the most: where the app sends the
/// account's data, and what it leaves on the disk next to it.
void main() {
  group('the Worker address', () {
    test('a bare host is given https, because that is what people paste', () {
      final uri = CloudConfig.tryParse('todo-tasks-api.ahmed.workers.dev');

      expect(uri.toString(), 'https://todo-tasks-api.ahmed.workers.dev');
    });

    test('a path after the host is dropped, so paths are the app\'s business',
        () {
      final uri = CloudConfig.tryParse('https://todo-tasks-api.ahmed.workers.dev/api/tasks');

      expect(uri.toString(), 'https://todo-tasks-api.ahmed.workers.dev');
    });

    test('the shipped placeholder is not a usable address', () {
      expect(CloudConfig.isPlaceholder(CloudConfig.defaultWorkerUrl), isTrue);
      expect(CloudConfig.tryParse(CloudConfig.defaultWorkerUrl), isNull);
      expect(CloudConfig.tryParse('   '), isNull);
    });

    test('a local Worker keeps its port', () {
      final uri = CloudConfig.tryParse(CloudConfig.localWorkerUrl);

      expect(uri.toString(), 'http://127.0.0.1:8787');
    });

    test('what the user typed is stored clean', () {
      expect(CloudConfig.normalize('  todo-tasks-api.ahmed.workers.dev/  '),
          'https://todo-tasks-api.ahmed.workers.dev');
    });
  });

  group('what lands on the disk', () {
    test('the tokens are never written into the task file or the sync file',
        () async {
      final h = await createCloudHarness(
        tasks: <Task>[syncedTask(id: 't1', title: 'Call the bank')],
        signedIn: storedSession(access: 'access-secret', refresh: 'refresh-secret'),
      );
      addTearDown(h.dispose);
      h.api.onPush = (tasks) async => acceptAll(tasks);

      await h.sync.syncNow();

      final taskFile = await h.store.file.readAsString();
      final stateFile = await h.stateStore.file.readAsString();
      for (final secret in <String>['access-secret', 'refresh-secret']) {
        expect(taskFile.contains(secret), isFalse,
            reason: 'the task file must never carry a token');
        expect(stateFile.contains(secret), isFalse,
            reason: 'the sync file must never carry a token');
      }
      // The account is stamped, so the rows cannot change hands silently.
      expect(stateFile.contains('u_ahmed'), isTrue);
      expect(File(h.store.file.path).existsSync(), isTrue);
    });

    test('a saved session does not print its tokens', () {
      final session = storedSession(access: 'access-secret', refresh: 'refresh-secret');
      final tokens = session.tokens;

      expect('$session', isNot(contains('access-secret')));
      expect('$session', isNot(contains('refresh-secret')));
      expect('$tokens', isNot(contains('access-secret')));
      expect('$tokens', isNot(contains('refresh-secret')));
      expect('${CloudException(kind: CloudErrorKind.offline, code: 'offline', message: 'x')}',
          isNot(contains('secret')));
    });
  });
}
