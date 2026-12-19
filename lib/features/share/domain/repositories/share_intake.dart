import 'package:meta/meta.dart';

/// Something another app handed to Todo Tasks, or the home-screen widget asked
/// for.
@immutable
class ShareRequest {
  const ShareRequest({this.text, this.quickAdd = false});

  /// Text another app shared. Only `text/plain` is accepted: an image or a
  /// file would need a permission this app never asks for.
  final String? text;

  /// True when the request is only "open the quick add field".
  final bool quickAdd;

  bool get isEmpty => text == null && !quickAdd;
}

/// The way text and widget taps reach the app.
///
/// Android delivers them through the activity's intent, which is why the
/// contract exists: the shell reads one stream and a test can push a share
/// without an activity.
abstract class ShareIntake {
  /// What the app was launched with, read once. Covers a cold start, when the
  /// intent arrived before Dart was listening.
  Future<ShareRequest?> takeInitial();

  /// Requests that arrive while the app is running.
  Stream<ShareRequest> get requests;
}
