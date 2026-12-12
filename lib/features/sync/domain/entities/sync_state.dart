/// What the app remembers about the last sync, kept in its own file next to the
/// tasks so it is never confused with task data.
///
/// It holds no tokens and nothing secret: the account id, the server's pull
/// cursor, and one timestamp per task, which is how the app knows which rows
/// changed since they were last accepted by the server.
class SyncState {
  const SyncState({
    this.ownerUserId,
    this.ownerEmail,
    this.cursor = 0,
    this.syncedUpdatedAt = const <String, int>{},
    this.knownIds = const <String>{},
    this.lastSyncedAt,
  });

  /// The account whose rows are in the local task file. Null means the file has
  /// never been bound to an account.
  final String? ownerUserId;
  final String? ownerEmail;

  /// The server's pull position: everything above this number is still to come.
  final int cursor;

  /// Task id to the `updatedAt` (milliseconds since the epoch) the server last
  /// agreed with. A task whose stamp differs has local changes to push.
  final Map<String, int> syncedUpdatedAt;

  /// Ids the server has a row for. An id that is here but no longer in the
  /// local file is a task deleted here and still waiting to be deleted there.
  final Set<String> knownIds;

  final DateTime? lastSyncedAt;

  bool get isBound => ownerUserId != null;

  SyncState copyWith({
    String? ownerUserId,
    String? ownerEmail,
    int? cursor,
    Map<String, int>? syncedUpdatedAt,
    Set<String>? knownIds,
    DateTime? lastSyncedAt,
  }) {
    return SyncState(
      ownerUserId: ownerUserId ?? this.ownerUserId,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      cursor: cursor ?? this.cursor,
      syncedUpdatedAt: syncedUpdatedAt ?? this.syncedUpdatedAt,
      knownIds: knownIds ?? this.knownIds,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'ownerUserId': ownerUserId,
        'ownerEmail': ownerEmail,
        'cursor': cursor,
        'syncedUpdatedAt': syncedUpdatedAt,
        'knownIds': knownIds.toList()..sort(),
        'lastSyncedAt': lastSyncedAt?.toUtc().toIso8601String(),
      };

  factory SyncState.fromJson(Map<String, Object?> json) {
    final stamps = <String, int>{};
    final rawStamps = json['syncedUpdatedAt'];
    if (rawStamps is Map) {
      rawStamps.forEach((key, value) {
        if (key is String && value is num) stamps[key] = value.toInt();
      });
    }
    final ids = <String>{};
    final rawIds = json['knownIds'];
    if (rawIds is List) {
      for (final id in rawIds) {
        if (id is String && id.isNotEmpty) ids.add(id);
      }
    }
    return SyncState(
      ownerUserId: json['ownerUserId'] as String?,
      ownerEmail: json['ownerEmail'] as String?,
      cursor: (json['cursor'] as num?)?.toInt() ?? 0,
      syncedUpdatedAt: stamps,
      knownIds: ids,
      lastSyncedAt: DateTime.tryParse((json['lastSyncedAt'] as String?) ?? ''),
    );
  }
}

/// Reads and writes [SyncState] as `sync_state.json` in the data folder.
