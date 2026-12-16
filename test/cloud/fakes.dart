import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/data/api.dart';
import 'package:todo_tasks/app/di/cloud_services.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/core/network/api_client.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/sync/data/datasources/token_store.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/sync/data/datasources/sync_state_store.dart';

/// A clock the tests can move, so "newer" is never a matter of luck.
FixedClock cloudClock([DateTime? now]) =>
    FixedClock(now ?? DateTime(2026, 12, 8, 10, 0));

CloudUser cloudUser({
  String id = 'u_ahmed',
  String email = 'ahmed@example.com',
}) => CloudUser(id: id, email: email);

CloudTokens cloudTokens({
  String access = 'access-1',
  String refresh = 'refresh-1',
  DateTime? expiresAt,
}) => CloudTokens(
  accessToken: access,
  refreshToken: refresh,
  accessExpiresAt: expiresAt ?? DateTime(2026, 12, 8, 10, 15),
  refreshExpiresAt: DateTime(2027, 1, 7, 10, 0),
);

StoredSession storedSession({
  String id = 'u_ahmed',
  String email = 'ahmed@example.com',
  String access = 'access-1',
  String refresh = 'refresh-1',
  DateTime? expiresAt,
}) => StoredSession(
  user: cloudUser(id: id, email: email),
  tokens: cloudTokens(access: access, refresh: refresh, expiresAt: expiresAt),
);

AuthResult authResult({
  String id = 'u_ahmed',
  String email = 'ahmed@example.com',
  String access = 'access-1',
  String refresh = 'refresh-1',
  DateTime? expiresAt,
}) => AuthResult(
  user: cloudUser(id: id, email: email),
  tokens: cloudTokens(access: access, refresh: refresh, expiresAt: expiresAt),
);

/// A task with a fixed `updatedAt`, so the conflict rule has something to
/// compare.
Task syncedTask({
  String id = 't1',
  String title = 'Task',
  DateTime? updatedAt,
  TaskStatus status = TaskStatus.notStarted,
  DateTime? scheduled,
}) {
  final stamp = updatedAt ?? DateTime(2026, 12, 8, 9, 0);
  return Task(
    id: id,
    title: title,
    scheduledDate: scheduled,
    status: status,
    createdAt: DateTime(2026, 12, 1, 8),
    updatedAt: stamp,
    sortIndex: 0,
  );
}

CloudTask remoteTask(Task task, {int cursor = 1, DateTime? deletedAt}) =>
    CloudTask(
      task: task,
      cursor: cursor,
      deletedAt: deletedAt,
      serverUpdatedAt: task.updatedAt,
    );

/// A scripted server: every call goes to a handler the test sets, and every
/// call is recorded so a test can assert what was sent.
class FakeCloudApi implements CloudApi {
  final List<String> calls = <String>[];

  Future<AuthResult> Function(String email, String password)? onLogin;
  Future<AuthResult> Function(String email, String password)? onRegister;
  Future<AuthResult> Function(String refreshToken)? onRefresh;
  Future<void> Function(String refreshToken)? onLogout;
  Future<TaskPage> Function(int cursor)? onPull;
  Future<PushResult> Function(List<CloudTask> tasks)? onPush;
  Future<CloudTask> Function(String id)? onDelete;

  @override
  Future<AuthResult> login({required String email, required String password}) {
    calls.add('login:$email');
    final handler = onLogin;
    if (handler == null) throw StateError('No login handler was set.');
    return handler(email, password);
  }

  @override
  Future<AuthResult> register({
    required String email,
    required String password,
  }) {
    calls.add('register:$email');
    final handler = onRegister;
    if (handler == null) throw StateError('No register handler was set.');
    return handler(email, password);
  }

  @override
  Future<AuthResult> refresh({required String refreshToken}) {
    calls.add('refresh');
    final handler = onRefresh;
    if (handler == null) throw StateError('No refresh handler was set.');
    return handler(refreshToken);
  }

  @override
  Future<void> logout({required String refreshToken}) {
    calls.add('logout');
    final handler = onLogout;
    if (handler == null) return Future<void>.value();
    return handler(refreshToken);
  }

  @override
  Future<TaskPage> pull({
    required String accessToken,
    int cursor = 0,
    int limit = 200,
  }) {
    calls.add('pull:$cursor');
    final handler = onPull;
    if (handler == null) {
      return Future<TaskPage>.value(
        TaskPage(tasks: const <CloudTask>[], cursor: cursor, hasMore: false),
      );
    }
    return handler(cursor);
  }

  @override
  Future<PushResult> push({
    required String accessToken,
    required List<CloudTask> tasks,
  }) {
    calls.add('push:${tasks.map((task) => task.task.id).join(',')}');
    final handler = onPush;
    if (handler == null) {
      return Future<PushResult>.value(
        const PushResult(results: <PushItemResult>[]),
      );
    }
    return handler(tasks);
  }

  @override
  Future<CloudTask> deleteTask({
    required String accessToken,
    required String id,
  }) {
    calls.add('delete:$id');
    final handler = onDelete;
    if (handler == null) {
      return Future<CloudTask>.value(remoteTask(syncedTask(id: id)));
    }
    return handler(id);
  }
}

/// Answers every push by accepting it, which is what a quiet sync looks like.
PushResult acceptAll(List<CloudTask> tasks) => PushResult(
  results: <PushItemResult>[
    for (final task in tasks)
      PushItemResult(id: task.task.id, applied: true, task: task),
  ],
);

/// One HTTP answer, scripted. Records what the client sent.
class FakeTransport implements HttpTransport {
  FakeTransport(this.handler);

  final HttpReply Function(
    String method,
    Uri url,
    Map<String, String> headers,
    String? body,
  )
  handler;

  final List<FakeRequest> requests = <FakeRequest>[];

  @override
  Future<HttpReply> send({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    String? body,
  }) async {
    requests.add(
      FakeRequest(
        method: method,
        url: url,
        headers: Map<String, String>.of(headers),
        body: body,
      ),
    );
    return handler(method, url, headers, body);
  }
}

class FakeRequest {
  const FakeRequest({
    required this.method,
    required this.url,
    required this.headers,
    required this.body,
  });

  final String method;
  final Uri url;
  final Map<String, String> headers;
  final String? body;
}

/// Everything a cloud test needs, wired the way `main` wires it: a real data
/// folder, a real task store, a scripted server, and an in-memory token store.
class CloudHarness {
  CloudHarness({
    required this.dir,
    required this.clock,
    required this.store,
    required this.repo,
    required this.settings,
    required this.api,
    required this.tokens,
    required this.session,
    required this.stateStore,
    required this.cache,
    required this.sync,
  });

  final Directory dir;
  final FixedClock clock;
  final TaskStore store;
  final TaskRepository repo;
  final AppSettings settings;
  final FakeCloudApi api;
  final MemoryTokenStore tokens;
  final CloudSession session;
  final SyncStateStore stateStore;
  final AccountCache cache;
  final SyncController sync;

  CloudServices get services => CloudServices(session: session, sync: sync);

  Future<void> dispose() async {
    sync.dispose();
    session.dispose();
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}

Future<CloudHarness> createCloudHarness({
  DateTime? now,
  Timer Function(Duration interval, void Function(Timer))? periodic,
  List<Task> tasks = const <Task>[],
  StoredSession? signedIn,
  String? workerUrl,
  String ownerUserId = 'u_ahmed',
  String ownerEmail = 'ahmed@example.com',
}) async {
  final dir = await Directory.systemTemp.createTemp('todo_cloud_test');
  final clock = cloudClock(now);
  final store = TaskStore(dataDir: dir, clock: clock);
  if (tasks.isNotEmpty) await store.save(tasks);

  final stateStore = SyncStateStore(dataDir: dir.path);
  if (signedIn != null) {
    // The rows on disk belong to the account that is signed in. Nothing has
    // been pushed yet: every local row is still waiting to go up.
    await stateStore.save(
      SyncState(ownerUserId: signedIn.user.id, ownerEmail: signedIn.user.email),
    );
  } else if (tasks.isNotEmpty) {
    // Rows left behind by an earlier session, with no tokens to match.
    await stateStore.save(
      SyncState(ownerUserId: ownerUserId, ownerEmail: ownerEmail),
    );
  }

  final tokens = MemoryTokenStore(signedIn);
  final api = FakeCloudApi();
  final session = CloudSession(api: api, tokens: tokens, clock: clock);
  await session.restore();

  final cache = AccountCache(store: store, state: stateStore);
  final repo = TaskRepository(store: store, clock: clock, random: Random(7));
  await repo.load(source: await cache.loadFor(session.user?.id));

  final settings = AppSettings(
    store: SettingsStore(dataDir: dir.path),
    workerUrl: workerUrl ?? 'https://todo-tasks-api.example.workers.dev',
  );

  final sync = SyncController(
    api: api,
    session: session,
    repository: repo,
    stateStore: stateStore,
    cache: cache,
    clock: clock,
    periodic: periodic ?? Timer.periodic,
  );

  return CloudHarness(
    dir: dir,
    clock: clock,
    store: store,
    repo: repo,
    settings: settings,
    api: api,
    tokens: tokens,
    session: session,
    stateStore: stateStore,
    cache: cache,
    sync: sync,
  );
}
