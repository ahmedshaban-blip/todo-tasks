import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/share/data/method_channel_share_intake.dart';
import 'package:todo_tasks/features/share/data/trim_shared_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(MethodChannelShareIntake.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void answerWith({String? share, bool quickAdd = false}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'takeShare':
              return share;
            case 'takeQuickAdd':
              return quickAdd;
          }
          return null;
        });
  }

  test('a cold start reads the share the activity was launched with', () async {
    answerWith(share: 'call the bank tomorrow');
    final intake = MethodChannelShareIntake();
    final request = await intake.takeInitial();
    expect(request?.text, 'call the bank tomorrow');
    expect(request?.quickAdd, isFalse);
  });

  test('a widget tap with no text is a quick add request', () async {
    answerWith(quickAdd: true);
    final intake = MethodChannelShareIntake();
    final request = await intake.takeInitial();
    expect(request?.text, isNull);
    expect(request?.quickAdd, isTrue);
  });

  test('nothing waiting reads as nothing', () async {
    answerWith();
    final intake = MethodChannelShareIntake();
    expect(await intake.takeInitial(), isNull);
  });

  test('a warm start is pushed to the running app', () async {
    answerWith();
    final intake = MethodChannelShareIntake();
    final seen = <String?>[];
    final sub = intake.requests.listen((request) => seen.add(request.text));
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          MethodChannelShareIntake.channelName,
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('shared', 'buy milk'),
          ),
          (_) {},
        );
    await pumpEventQueue();
    expect(seen, <String>['buy milk']);
    await sub.cancel();
  });

  test('shared text is trimmed, collapsed and cut, and nothing else', () {
    expect(trimSharedText('  call   the\nbank  '), 'call the bank');
    expect(trimSharedText('   '), '');
    final long = 'a' * 900;
    expect(trimSharedText(long).length, 500);
    // A link is left as text: the app never opens one by itself.
    expect(trimSharedText('https://example.com/x'), 'https://example.com/x');
  });
}
