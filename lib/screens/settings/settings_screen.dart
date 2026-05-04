import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/sync_result.dart';
import '../../providers/providers.dart';
import '../../services/permission_service.dart';
import '../../utils/date_helpers.dart';

const _githubUrl = 'https://github.com/AaronKhoolb/APSync';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  PermissionStatuses? _perms;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPerms();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshPerms();
  }

  Future<void> _refreshPerms() async {
    if (kIsWeb) return;
    final p = await ref.read(permissionServiceProvider).check();
    if (mounted) setState(() => _perms = p);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final sync = ref.watch(syncProvider);
    final perms = _perms;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (!kIsWeb)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: FilledButton.icon(
                onPressed: sync.status == SyncStatus.syncing
                    ? null
                    : () => ref.read(syncProvider.notifier).run(),
                icon: sync.status == SyncStatus.syncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.sync),
                label: Text(
                    sync.status == SyncStatus.syncing ? 'Syncing…' : 'Sync now'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ),

          _SectionHeader('Timetable'),
          ListTile(
            leading: const Icon(Icons.school_outlined),
            title: const Text('Intake'),
            subtitle: Text(settings.intake.isEmpty ? 'Not set' : settings.intake),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/onboarding/intake'),
          ),
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: const Text('Groups'),
            subtitle: Text(
              settings.selectedGroupings.isEmpty
                  ? 'None selected'
                  : settings.selectedGroupings.join(', '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/onboarding/grouping'),
          ),

          if (!kIsWeb) ...[
            _SectionHeader('Calendar'),
            ListTile(
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Target calendar'),
              subtitle: Text(
                settings.calendarName.isEmpty
                    ? 'Not selected'
                    : settings.calendarName,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/onboarding/calendar'),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Last synced'),
              subtitle: Text(
                settings.lastSyncedAt != null
                    ? formatLastSync(settings.lastSyncedAt!)
                    : 'Never',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.alarm_outlined),
              title: const Text('Event reminders'),
              subtitle: Text(formatReminderSummary(settings.reminderMinutes)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickReminders(context, ref, settings.reminderMinutes),
            ),
            _SectionHeader('Calendar Cleanup'),
            ListTile(
              leading: Icon(Icons.cleaning_services_outlined,
                  color: Theme.of(context).colorScheme.primary),
              title: const Text('Clean up past events'),
              subtitle: const Text('Remove synced events that have already ended'),
              onTap: () =>
                  _confirmCleanPastEvents(context, ref, settings.calendarId),
            ),
            ListTile(
              leading: Icon(Icons.delete_sweep_outlined,
                  color: Theme.of(context).colorScheme.error),
              title: const Text('Delete all synced events'),
              subtitle: const Text('Remove all events created by APSync'),
              onTap: () => _confirmDeleteAll(context, ref, settings.calendarId),
            ),
            _SectionHeader('Sync & Notifications'),
            SwitchListTile(
              secondary: const Icon(Icons.sync_outlined),
              title: const Text('Background sync'),
              subtitle: const Text('Check for changes every 12 hours'),
              value: settings.backgroundSyncEnabled,
              onChanged: (v) => ref
                  .read(settingsProvider.notifier)
                  .update(settings.copyWith(backgroundSyncEnabled: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Change notifications'),
              subtitle: const Text('Notify when timetable changes'),
              value: settings.notificationsEnabled,
              onChanged: (v) => ref
                  .read(settingsProvider.notifier)
                  .update(settings.copyWith(notificationsEnabled: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.auto_delete_outlined),
              title: const Text('Auto-delete past events'),
              subtitle: const Text('Remove past events after each sync'),
              value: settings.autoDeletePastEvents,
              onChanged: (v) => ref
                  .read(settingsProvider.notifier)
                  .update(settings.copyWith(autoDeletePastEvents: v)),
            ),
            _SectionHeader('Permissions'),
            _PermRow(
              icon: Icons.calendar_today_outlined,
              label: 'Calendar',
              granted: perms?.calendarGranted ?? false,
              blocked: perms?.calendarBlocked ?? false,
              onTap: () =>
                  ref.read(permissionServiceProvider).openSettings(),
            ),
            _PermRow(
              icon: Icons.notifications_outlined,
              label: 'Notifications',
              granted: perms?.notificationGranted ?? false,
              blocked: perms?.notificationBlocked ?? false,
              onTap: () =>
                  ref.read(permissionServiceProvider).openSettings(),
            ),
          ],

          _SectionHeader('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('APSync'),
            subtitle: Text('v1.0.0 · ${kIsWeb ? 'Web' : 'Android'}'),
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Source code'),
            subtitle: const Text('github.com/AaronKhoolb/APSync'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _openGithub(context),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  static const _reminderOptions = <int>[
    5, 10, 15, 30, 60, 120, 1440, 2880, 10080,
  ];

  void _pickReminders(BuildContext context, WidgetRef ref, List<int> current) {
    final selected = current.toSet();
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Remind me before class'),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: _reminderOptions.map((m) {
                return CheckboxListTile(
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: selected.contains(m),
                  title: Text(formatReminder(m)),
                  onChanged: (v) {
                    setSt(() {
                      if (v == true) {
                        selected.add(m);
                      } else {
                        selected.remove(m);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                final s = ref.read(settingsProvider);
                final list = selected.toList()..sort();
                ref.read(settingsProvider.notifier).update(
                      s.copyWith(reminderMinutes: list),
                    );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGithub(BuildContext context) async {
    final uri = Uri.parse(_githubUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open browser')),
      );
    }
  }

  void _confirmDeleteAll(BuildContext context, WidgetRef ref, String calendarId) {
    if (calendarId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No calendar selected')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded,
            color: Theme.of(ctx).colorScheme.error, size: 32),
        title: const Text('Delete all synced events?'),
        content: const Text(
          'This will permanently remove ALL events created by APSync '
          'from your calendar. Your own events will NOT be affected.\n\n'
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final count = await ref
                  .read(calendarServiceProvider)
                  .deleteAllSyncedEvents(calendarId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Deleted $count event${count == 1 ? '' : 's'}')),
                );
              }
            },
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
  }

  void _confirmCleanPastEvents(BuildContext context, WidgetRef ref, String calendarId) {
    if (calendarId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No calendar selected')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.cleaning_services_outlined,
            color: Theme.of(ctx).colorScheme.primary, size: 32),
        title: const Text('Clean up past events?'),
        content: const Text(
          'This will remove APSync events that have already ended. '
          'Future and ongoing events will be kept.\n\n'
          'Your own events will NOT be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final count = await ref
                  .read(calendarServiceProvider)
                  .deletePastEvents(calendarId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          count > 0
                              ? 'Cleaned up $count past event${count == 1 ? '' : 's'}'
                              : 'No past events to clean up')),
                );
              }
            },
            child: const Text('Clean up'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  const _PermRow({
    required this.icon,
    required this.label,
    required this.granted,
    required this.blocked,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool granted;
  final bool blocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = granted
        ? Colors.green.shade600
        : blocked
            ? scheme.error
            : scheme.onSurfaceVariant;
    final statusText = granted
        ? 'Allowed'
        : blocked
            ? 'Blocked — tap to open settings'
            : 'Not granted';
    final statusIcon = granted
        ? Icons.check_circle
        : blocked
            ? Icons.block
            : Icons.radio_button_unchecked;

    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Row(
        children: [
          Icon(statusIcon, size: 14, color: color),
          const SizedBox(width: 4),
          Expanded(
            child: Text(statusText, style: TextStyle(color: color)),
          ),
        ],
      ),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: onTap,
    );
  }
}
