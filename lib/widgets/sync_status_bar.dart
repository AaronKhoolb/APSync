import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/sync_result.dart';
import '../providers/providers.dart';
import '../utils/date_helpers.dart';

class SyncStatusBar extends ConsumerWidget {
  const SyncStatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncProvider);
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: _bgColor(sync.status, scheme),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _leading(sync.status, scheme),
          const SizedBox(width: 10),
          Expanded(child: _label(context, sync, settings.lastSyncedAt, scheme)),
          if (sync.status == SyncStatus.idle ||
              sync.status == SyncStatus.success ||
              sync.status == SyncStatus.error)
            TextButton(
              onPressed: () => ref.read(syncProvider.notifier).run(),
              child: const Text('Sync now'),
            ),
        ],
      ),
    );
  }

  Color _bgColor(SyncStatus s, ColorScheme scheme) => switch (s) {
        SyncStatus.syncing => scheme.primaryContainer,
        SyncStatus.success => scheme.secondaryContainer,
        SyncStatus.error => scheme.errorContainer,
        SyncStatus.idle => scheme.surfaceContainerLow,
      };

  Widget _leading(SyncStatus s, ColorScheme scheme) => switch (s) {
        SyncStatus.syncing => SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: scheme.onPrimaryContainer,
            ),
          ),
        SyncStatus.success =>
          Icon(Icons.check_circle_outline, size: 16, color: scheme.onSecondaryContainer),
        SyncStatus.error =>
          Icon(Icons.error_outline, size: 16, color: scheme.onErrorContainer),
        SyncStatus.idle =>
          Icon(Icons.sync, size: 16, color: scheme.onSurfaceVariant),
      };

  Widget _label(
    BuildContext context,
    SyncResult sync,
    DateTime? lastSynced,
    ColorScheme scheme,
  ) {
    final textStyle = Theme.of(context).textTheme.bodySmall;
    return switch (sync.status) {
      SyncStatus.syncing => Text('Syncing…', style: textStyle),
      SyncStatus.success => Text(
          sync.hasChanges ? sync.summary : 'Up to date',
          style: textStyle,
        ),
      SyncStatus.error => Text(
          'Sync failed',
          style: textStyle?.copyWith(color: scheme.onErrorContainer),
        ),
      SyncStatus.idle => Text(
          lastSynced != null
              ? 'Last synced ${formatLastSync(lastSynced)}'
              : 'Not synced yet',
          style: textStyle,
        ),
    };
  }
}
