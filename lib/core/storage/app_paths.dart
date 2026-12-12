import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The platforms whose writable folders this app has to find. Named here
/// rather than taken from `dart:io` at the call site so a test can ask for
/// "the Android answer" on any machine.
enum AppPlatform { android, ios, windows, macOS, linux }

/// Where the app keeps its data.
///
/// On Windows, macOS and Linux the folder comes from the environment, which
/// needs no plugin and no native call: the same JSON files stay where they
/// have always been, so a Windows install keeps reading the tasks it wrote
/// yesterday.
///
/// Android and iOS have neither `HOME` nor a writable working directory: the
/// app is given one private folder by the system, and asking for it is a call
/// into the platform. That call is `path_provider`; on Android it returns the
/// app's own support folder (`/data/user/0/<application id>/files`), which
/// belongs to this app alone and disappears when it is uninstalled.
class AppPaths {
  const AppPaths({required this.dataDir});

  final String dataDir;

  static const String folderName = 'TodoTasks';

  /// Resolves the data folder, creating nothing: the store creates the folder
  /// when it first saves.
  ///
  /// [environment], [platform] and [supportDirectory] exist so the tests can
  /// ask for a Windows answer, an Android answer or a fixed folder without
  /// being on that platform. The running app passes none of them.
  static Future<AppPaths> resolve({
    Map<String, String>? environment,
    String? overrideDataDir,
    AppPlatform? platform,
    Future<String?> Function()? supportDirectory,
  }) async {
    if (overrideDataDir != null && overrideDataDir.isNotEmpty) {
      return AppPaths(dataDir: overrideDataDir);
    }

    final target = platform ?? currentPlatform;

    if (target == AppPlatform.android || target == AppPlatform.ios) {
      final base = await (supportDirectory ?? _platformSupportDirectory)();
      if (base == null || base.isEmpty) {
        throw AppPathsException(
          'The platform did not give the app a data folder, so there is '
          'nowhere to keep the tasks.',
        );
      }
      return AppPaths(dataDir: p.join(base, folderName));
    }

    final env = environment ?? Platform.environment;

    if (target == AppPlatform.windows) {
      final base =
          env['LOCALAPPDATA'] ?? env['APPDATA'] ?? Directory.current.path;
      return AppPaths(dataDir: p.join(base, folderName));
    }
    if (target == AppPlatform.macOS) {
      final home = env['HOME'] ?? Directory.current.path;
      return AppPaths(
        dataDir: p.join(home, 'Library', 'Application Support', folderName),
      );
    }

    // Linux, and anything else that follows the XDG layout.
    final xdg = env['XDG_DATA_HOME'];
    final home = env['HOME'] ?? Directory.current.path;
    final base = (xdg != null && xdg.isNotEmpty)
        ? xdg
        : p.join(home, '.local', 'share');
    return AppPaths(dataDir: p.join(base, 'todo_tasks'));
  }

  /// The platform this build is running on, from `dart:io`, which is what the
  /// binary actually is. Not `defaultTargetPlatform`: that one is about the
  /// look of the widgets, and a widget test on a Linux machine reports
  /// Android.
  static AppPlatform get currentPlatform {
    if (Platform.isAndroid) return AppPlatform.android;
    if (Platform.isIOS) return AppPlatform.ios;
    if (Platform.isWindows) return AppPlatform.windows;
    if (Platform.isMacOS) return AppPlatform.macOS;
    return AppPlatform.linux;
  }

  static Future<String?> _platformSupportDirectory() async {
    try {
      final directory = await getApplicationSupportDirectory();
      return directory.path;
    } on MissingPlatformDirectoryException {
      // path_provider says "the platform named no folder" this way. It is the
      // same situation as an empty answer, so it gets the same answer from
      // here: one error type, thrown by one place.
      return null;
    }
  }
}

/// Raised when the platform will not name a folder. The app cannot start
/// without one, and inventing a fallback would quietly keep the tasks
/// somewhere a phone clears.
class AppPathsException implements Exception {
  const AppPathsException(this.message);

  final String message;

  @override
  String toString() => 'AppPathsException: $message';
}
