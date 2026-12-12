class BackupInfo {
  const BackupInfo({
    required this.path,
    required this.createdAt,
    required this.taskCount,
    required this.sizeBytes,
  });

  final String path;
  final DateTime createdAt;
  final int taskCount;
  final int sizeBytes;

  /// The file's name without its folder. Both separators are handled, because
  /// the same value can come from a Windows path and an Android one.
  String get fileName {
    final index = path.replaceAll(r'\\', '/').lastIndexOf('/');
    return index == -1 ? path : path.substring(index + 1);
  }
}
