import 'dart:io';

/// Whether the device currently has a network at all.
///
/// The app is offline-first: a task is saved locally and the cloud catches up
/// when it can, so nothing branches on this yet. It is here as the one place a
/// caller would ask, rather than each feature growing its own check, and it is
/// registered in the composition root so a future decision (skip a sync that
/// cannot land, say) has a seam to hang on.
abstract class NetworkInfo {
  Future<bool> get isConnected;
}

/// Asks the platform's own resolver, which is the cheapest honest answer
/// available without a connectivity plugin.
class IoNetworkInfo implements NetworkInfo {
  IoNetworkInfo({
    this.host = 'one.one.one.one',
    this.timeout = const Duration(seconds: 3),
  });

  final String host;
  final Duration timeout;

  @override
  Future<bool> get isConnected async {
    try {
      final result = await InternetAddress.lookup(host).timeout(timeout);
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on Object {
      return false;
    }
  }
}
