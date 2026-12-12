/// A listener list, in pure Dart.
///
/// Flutter's `ChangeNotifier` does the same job, but a domain object that uses
/// it drags the framework into the domain layer. This is the whole of what the
/// app needs from it: add, remove, notify, dispose.
mixin Listeners {
  final List<void Function()> _listeners = <void Function()>[];

  bool _disposed = false;

  bool get isDisposed => _disposed;

  void addListener(void Function() listener) {
    if (_disposed) return;
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void notifyListeners() {
    if (_disposed) return;
    // A listener that removes itself while being called must not break the
    // loop, so the list is walked as it was when the notification started.
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }

  void dispose() {
    _disposed = true;
    _listeners.clear();
  }
}
