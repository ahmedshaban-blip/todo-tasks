import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/sync/data/api.dart';
import 'package:todo_tasks/core/network/api_client.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';

import 'fakes.dart';

/// The HTTP layer on its own: the address it builds, the headers it sends, and
/// how a server's answer becomes something the app can act on.
void main() {
  final now = DateTime(2026, 12, 8, 10, 0);

  HttpCloudApi apiWith(FakeTransport transport) => HttpCloudApi(
    baseUrl: () => Uri.parse('https://todo-tasks-api.example.workers.dev'),
    transport: transport,
    clock: cloudClock(now),
  );

  HttpReply json(Object? body, [int status = 200]) =>
      HttpReply(status: status, body: jsonEncode(body));

  test(
    'signing in posts the email and the password to the login endpoint',
    () async {
      final transport = FakeTransport(
        (method, url, headers, body) => json(<String, Object?>{
          'user': <String, Object?>{
            'id': 'u_ahmed',
            'email': 'ahmed@example.com',
            'createdAt': '2026-12-08T08:00:00.000Z',
          },
          'accessToken': 'access-1',
          'tokenType': 'Bearer',
          'expiresIn': 900,
          'refreshToken': 'refresh-1',
          'refreshTokenExpiresAt': '2027-01-07T08:00:00.000Z',
        }),
      );
      final api = apiWith(transport);

      final result = await api.login(
        email: 'ahmed@example.com',
        password: 'password1',
      );

      final request = transport.requests.single;
      expect(request.method, 'POST');
      expect(
        request.url.toString(),
        'https://todo-tasks-api.example.workers.dev/api/auth/login',
      );
      expect(
        jsonDecode(request.body!) as Map<String, Object?>,
        <String, Object?>{
          'email': 'ahmed@example.com',
          'password': 'password1',
        },
      );
      expect(request.headers.containsKey('authorization'), isFalse);
      expect(result.user.id, 'u_ahmed');
      expect(result.tokens.accessToken, 'access-1');
      expect(
        result.tokens.accessExpiresAt,
        now.add(const Duration(minutes: 15)),
      );
    },
  );

  test('a task call carries the access token', () async {
    final transport = FakeTransport(
      (method, url, headers, body) => json(<String, Object?>{
        'tasks': <Object?>[],
        'cursor': 0,
        'hasMore': false,
        'serverTime': '2026-12-08T10:00:00.000Z',
      }),
    );

    await apiWith(transport).pull(accessToken: 'access-1');

    expect(
      transport.requests.single.headers['authorization'],
      'Bearer access-1',
    );
  });

  test(
    'a pull asks for everything above the cursor and parses the page',
    () async {
      final transport = FakeTransport(
        (method, url, headers, body) => json(<String, Object?>{
          'tasks': <Object?>[
            <String, Object?>{
              'id': 't1',
              'title': 'Call the bank',
              'notes': '',
              'scheduledDate': '2026-12-08',
              'dueDate': null,
              'status': 'notStarted',
              'priority': 'medium',
              'tags': <String>['money'],
              'checklist': <Object?>[
                <String, Object?>{
                  'id': 'c1',
                  'text': 'Find the number',
                  'done': false,
                },
              ],
              'sortIndex': 0,
              'createdAt': '2026-12-08T08:00:00.000Z',
              'updatedAt': '2026-12-08T09:00:00.000Z',
              'completedAt': null,
              'archivedAt': null,
              'deletedAt': null,
              'serverUpdatedAt': '2026-12-08T09:00:01.000Z',
              'cursor': 7,
            },
          ],
          'cursor': 7,
          'hasMore': true,
        }),
      );

      final page = await apiWith(transport)
          .pull(accessToken: 'access-1', cursor: 4, limit: 50);

      final request = transport.requests.single;
      expect(request.url.queryParameters, <String, String>{
        'cursor': '4',
        'limit': '50',
      });
      expect(page.cursor, 7);
      expect(page.hasMore, isTrue);
      expect(page.tasks.single.task.title, 'Call the bank');
      expect(page.tasks.single.cursor, 7);
      expect(page.tasks.single.task.checklist.single.text, 'Find the number');
    },
  );

  test('the server error code and message come through unchanged', () async {
    final transport = FakeTransport(
      (method, url, headers, body) => json(<String, Object?>{
        'error': 'invalid_credentials',
        'message': 'That email or password is not right.',
      }, 401),
    );

    await expectLater(
      apiWith(transport).login(email: 'a@b.com', password: 'password1'),
      throwsA(
        isA<CloudException>()
            .having((error) => error.code, 'code', 'invalid_credentials')
            .having((error) => error.kind, 'kind', CloudErrorKind.unauthorized)
            .having((error) => error.status, 'status', 401)
            .having(
              (error) => error.message,
              'message',
              'That email or password is not right.',
            ),
      ),
    );
  });

  test('a conflict carries the server copy of the task', () async {
    final transport = FakeTransport(
      (method, url, headers, body) => json(<String, Object?>{
        'error': 'conflict',
        'message': 'The server has a newer copy of this task.',
        'details': <String, Object?>{
          'task': <String, Object?>{
            'id': 't1',
            'title': 'Theirs',
            'notes': '',
            'scheduledDate': null,
            'dueDate': null,
            'status': 'notStarted',
            'priority': 'none',
            'tags': <String>[],
            'checklist': <Object?>[],
            'sortIndex': 0,
            'createdAt': '2026-12-08T08:00:00.000Z',
            'updatedAt': '2026-12-08T11:00:00.000Z',
            'completedAt': null,
            'archivedAt': null,
            'deletedAt': null,
            'serverUpdatedAt': '2026-12-08T11:00:00.000Z',
            'cursor': 9,
          },
        },
      }, 409),
    );

    await expectLater(
      apiWith(transport).push(
        accessToken: 'access-1',
        tasks: <CloudTask>[CloudTask(task: syncedTask(id: 't1'))],
      ),
      throwsA(
        isA<CloudException>()
            .having((error) => error.kind, 'kind', CloudErrorKind.conflict)
            .having(
              (error) => error.serverTask?.task.title,
              'serverTask',
              'Theirs',
            ),
      ),
    );
  });

  test('no connection is reported as offline, not as a server error', () async {
    final transport = FakeTransport(
      (method, url, headers, body) => throw const SocketException('no route'),
    );

    await expectLater(
      apiWith(transport).pull(accessToken: 'access-1'),
      throwsA(
        isA<CloudException>().having(
          (error) => error.kind,
          'kind',
          CloudErrorKind.offline,
        ),
      ),
    );
  });

  test('a push sends every task in the batch and reads each answer', () async {
    final transport = FakeTransport((method, url, headers, body) {
      expect(method, 'POST');
      expect(url.path, '/api/sync');
      final decoded = jsonDecode(body!) as Map<String, Object?>;
      final tasks = decoded['tasks']! as List<Object?>;
      expect(tasks, hasLength(2));
      final first = tasks.first! as Map<String, Object?>;
      expect(first['id'], 't1');
      expect(
        first['updatedAt'],
        DateTime(2026, 12, 8, 9, 0).toUtc().toIso8601String(),
      );
      return json(<String, Object?>{
        'results': <Object?>[
          <String, Object?>{'id': 't1', 'status': 'applied'},
          <String, Object?>{
            'id': 't2',
            'status': 'rejected',
            'error': 'invalid_title',
            'message': 'A task needs a title.',
          },
        ],
        'serverTime': '2026-12-08T10:00:00.000Z',
      });
    });

    final result = await apiWith(transport).push(
      accessToken: 'access-1',
      tasks: <CloudTask>[
        CloudTask(task: syncedTask(id: 't1')),
        CloudTask(task: syncedTask(id: 't2')),
      ],
    );

    expect(result.results, hasLength(2));
    expect(result.results.first.applied, isTrue);
    expect(result.results.last.applied, isFalse);
    expect(result.results.last.message, 'A task needs a title.');
  });

  test('a 500 is a server error with its status', () async {
    final transport = FakeTransport(
      (method, url, headers, body) => json(<String, Object?>{
        'error': 'internal_error',
        'message': 'Something went wrong on the server.',
      }, 500),
    );

    await expectLater(
      apiWith(transport).pull(accessToken: 'access-1'),
      throwsA(
        isA<CloudException>()
            .having((error) => error.kind, 'kind', CloudErrorKind.server)
            .having((error) => error.status, 'status', 500),
      ),
    );
  });

  test(
    'a Worker address that is not set is reported before any request',
    () async {
      final transport = FakeTransport(
        (method, url, headers, body) => json(<String, Object?>{}),
      );
      final api = HttpCloudApi(baseUrl: () => Uri(), transport: transport);

      await expectLater(
        api.pull(accessToken: 'access-1'),
        throwsA(
          isA<CloudException>().having(
            (error) => error.kind,
            'kind',
            CloudErrorKind.misconfigured,
          ),
        ),
      );
      expect(transport.requests, isEmpty);
    },
  );
}
