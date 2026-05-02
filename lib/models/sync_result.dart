import 'package:flutter/foundation.dart';

enum SyncStatus { idle, syncing, success, error }

@immutable
class SyncResult {
  const SyncResult({
    required this.status,
    this.added = 0,
    this.updated = 0,
    this.removed = 0,
    this.error,
    this.syncedAt,
  });

  const SyncResult.idle() : this(status: SyncStatus.idle);
  const SyncResult.syncing() : this(status: SyncStatus.syncing);

  factory SyncResult.success({
    required int added,
    required int updated,
    required int removed,
  }) =>
      SyncResult(
        status: SyncStatus.success,
        added: added,
        updated: updated,
        removed: removed,
        syncedAt: DateTime.now(),
      );

  factory SyncResult.failure(String error) =>
      SyncResult(status: SyncStatus.error, error: error);

  final SyncStatus status;
  final int added;
  final int updated;
  final int removed;
  final String? error;
  final DateTime? syncedAt;

  bool get hasChanges => added > 0 || updated > 0 || removed > 0;

  String get summary {
    if (status == SyncStatus.error) return 'Sync failed: $error';
    if (!hasChanges) return 'Already up to date';
    final parts = <String>[];
    if (added > 0) parts.add('$added added');
    if (updated > 0) parts.add('$updated updated');
    if (removed > 0) parts.add('$removed removed');
    return parts.join(', ');
  }
}
