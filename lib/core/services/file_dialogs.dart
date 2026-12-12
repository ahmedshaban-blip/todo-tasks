import 'package:file_selector/file_selector.dart';

/// Save and open dialogs, behind an interface so widget tests never open a
/// native window.
abstract class FileDialogs {
  Future<String?> pickSavePath({required String suggestedName});

  Future<String?> pickOpenPath();
}

class NativeFileDialogs implements FileDialogs {
  const NativeFileDialogs();

  static const XTypeGroup _jsonGroup = XTypeGroup(
    label: 'JSON',
    extensions: <String>['json'],
  );

  @override
  Future<String?> pickSavePath({required String suggestedName}) async {
    final location = await getSaveLocation(
      suggestedName: suggestedName,
      acceptedTypeGroups: const <XTypeGroup>[_jsonGroup],
    );
    return location?.path;
  }

  @override
  Future<String?> pickOpenPath() async {
    final file = await openFile(
      acceptedTypeGroups: const <XTypeGroup>[_jsonGroup],
    );
    return file?.path;
  }
}
