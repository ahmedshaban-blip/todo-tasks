import 'dart:async';

import 'package:flutter/services.dart';

import 'package:todo_tasks/features/share/domain/repositories/share_intake.dart';

/// The Android activity's intents, read through one channel.
///
/// The activity holds a share until Dart takes it, so a cold start cannot lose
/// one: the initial pull happens after the app is up. A share that arrives
/// while the app is open is pushed as well, and the activity clears what it
/// held, so nothing is handed over twice.
class MethodChannelShareIntake implements ShareIntake {
  MethodChannelShareIntake({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'todo_tasks/intents';

  final MethodChannel _channel;
  final StreamController<ShareRequest> _requests =
      StreamController<ShareRequest>.broadcast();
  bool _listening = false;

  @override
  Stream<ShareRequest> get requests {
    if (!_listening) {
      _listening = true;
      _channel.setMethodCallHandler(_onCall);
    }
    return _requests.stream;
  }

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'shared':
        final text = call.arguments;
        if (text is String && text.trim().isNotEmpty) {
          _requests.add(ShareRequest(text: text));
        }
      case 'quickAdd':
        _requests.add(const ShareRequest(quickAdd: true));
    }
    return null;
  }

  @override
  Future<ShareRequest?> takeInitial() async {
    try {
      final shared = await _channel.invokeMethod<String>('takeShare');
      final quickAdd = await _channel.invokeMethod<bool>('takeQuickAdd');
      final request = ShareRequest(
        text: shared,
        quickAdd: quickAdd ?? false,
      );
      return request.isEmpty ? null : request;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
