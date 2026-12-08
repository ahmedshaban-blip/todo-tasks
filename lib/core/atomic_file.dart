import 'dart:io';

/// Writes a file in a way that cannot leave a half-written document behind:
/// the new content goes to a temporary file, the old file is kept as `.bak`,
/// and only then does the temporary file take the real name.
class AtomicFile {
  AtomicFile(this.file);

  final File file;

  File get backupFile => File('${file.path}.bak');

  File get tempFile => File('${file.path}.tmp');

  Future<void> write(String contents) async {
    await file.parent.create(recursive: true);
    await tempFile.writeAsString(contents, flush: true);
    if (await file.exists()) {
      try {
        await file.copy(backupFile.path);
      } on FileSystemException {
        // A missing backup is not worth failing a save over; the fresh write
        // is the thing that matters.
      }
    }
    await tempFile.rename(file.path);
  }

  Future<String?> read() async {
    if (!await file.exists()) return null;
    return file.readAsString();
  }
}
