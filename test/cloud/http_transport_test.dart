import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/core/network/api_client.dart';
import 'package:todo_tasks/core/network/dio_factory.dart';

void main() {
  late HttpServer server;
  late Uri base;
  late String seenMethod;
  late String seenBody;
  late Map<String, String> seenHeaders;
  int replyStatus = 200;
  String replyBody = '{"ok":true}';

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}');
    seenMethod = '';
    seenBody = '';
    seenHeaders = <String, String>{};
    replyStatus = 200;
    replyBody = '{"ok":true}';
    server.listen((HttpRequest request) async {
      seenMethod = request.method;
      seenHeaders = <String, String>{};
      request.headers.forEach((name, values) {
        seenHeaders[name.toLowerCase()] = values.join(',');
      });
      seenBody = await utf8.decoder.bind(request).join();
      request.response.statusCode = replyStatus;
      request.response.write(replyBody);
      await request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('a POST carries the body, the headers and the answer back', () async {
    final transport = DioHttpTransport();
    final reply = await transport.send(
      method: 'POST',
      url: base.resolve('/v1/tasks'),
      headers: <String, String>{
        'content-type': 'application/json',
        'authorization': 'Bearer token',
      },
      body: '{"title":"من الموبايل"}',
    );

    expect(seenMethod, 'POST');
    expect(seenBody, '{"title":"من الموبايل"}');
    expect(seenHeaders['authorization'], 'Bearer token');
    expect(
      seenHeaders['content-length'],
      utf8.encode('{"title":"من الموبايل"}').length.toString(),
    );
    expect(reply.status, 200);
    expect(reply.body, '{"ok":true}');
  });

  test('a GET sends no body', () async {
    final reply = await DioHttpTransport().send(
      method: 'GET',
      url: base.resolve('/v1/tasks'),
      headers: <String, String>{'accept': 'application/json'},
    );
    expect(seenMethod, 'GET');
    expect(seenBody, isEmpty);
    expect(reply.status, 200);
  });

  test('an error status is handed back, not thrown', () async {
    replyStatus = 401;
    replyBody = '{"error":"unauthorized"}';
    final reply = await DioHttpTransport().send(
      method: 'POST',
      url: base.resolve('/v1/session'),
      headers: const <String, String>{},
    );
    expect(reply.status, 401);
    expect(reply.body, '{"error":"unauthorized"}');
  });

  test('an empty answer is an empty string', () async {
    replyStatus = 204;
    replyBody = '';
    final reply = await DioHttpTransport().send(
      method: 'DELETE',
      url: base.resolve('/v1/tasks/1'),
      headers: const <String, String>{},
    );
    expect(reply.status, 204);
    expect(reply.body, isEmpty);
  });

  test('the transport has a default timeout', () {
    expect(DioHttpTransport().timeout, DioFactory.defaultTimeout);
    expect(DioFactory.defaultTimeout, const Duration(seconds: 20));
    expect(
      DioHttpTransport(
        dio: DioFactory.build(timeout: const Duration(seconds: 3)),
      ).timeout,
      const Duration(seconds: 3),
    );
  });
}
