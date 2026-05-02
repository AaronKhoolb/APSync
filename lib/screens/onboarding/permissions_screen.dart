import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../services/permission_service.dart';

/// One-stop permission gate. Asked once, up front, so the rest of onboarding
/// (and the home screen) can assume calendar + notification access.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with WidgetsBindingObserver {
  PermissionStatuses? _statuses;
  bool _busy = false;
  bool _hasPrompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // After returning from system Settings, re-poll status.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await ref.read(permissionServiceProvider).check();
    if (mounted) setState(() => _statuses = s);
  }

  Future<void> _grantAll() async {
    setState(() => _busy = true);
    final s = await ref.read(permissionServiceProvider).requestAll();
    if (!mounted) return;
    setState(() {
      _statuses = s;
      _busy = false;
      _hasPrompted = true;
    });
  }

  Future<void> _openSettings() async {
    await ref.read(permissionServiceProvider).openSettings();
    // didChangeAppLifecycleState handles the re-check on return.
  }

  @override
  Widget build(BuildContext context) {
    final statuses = _statuses;
    final scheme = Theme.of(context).colorScheme;
    final canContinue = statuses?.canContinue ?? false;
    final showSettingsHint = statuses?.anyBlocked ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Permissions')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'APSync needs a couple of things to work.',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "We ask once. You can change them anytime in Android Settings.",
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 24),
                    _PermTile(
                      icon: Icons.calendar_today_outlined,
                      title: 'Calendar',
                      subtitle:
                          'Required. Lets APSync write your classes into your phone calendar.',
                      granted: statuses?.calendarGranted ?? false,
                      blocked: statuses?.calendarBlocked ?? false,
                      required: true,
                    ),
                    const SizedBox(height: 12),
                    _PermTile(
                      icon: Icons.notifications_outlined,
                      title: 'Notifications',
                      subtitle:
                          'Optional. Tells you when classes get rescheduled or cancelled.',
                      granted: statuses?.notificationGranted ?? false,
                      blocked: statuses?.notificationBlocked ?? false,
                      required: false,
                    ),
                    if (showSettingsHint) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline,
                                color: scheme.onErrorContainer, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Android won't show the prompt again because you tapped \"Don't ask\". Open system settings to enable manually.",
                                style: TextStyle(
                                  color: scheme.onErrorContainer,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!canContinue && !showSettingsHint)
                    FilledButton.icon(
                      onPressed: _busy ? null : _grantAll,
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                          : const Icon(Icons.lock_open_outlined),
                      label: Text(
                          _hasPrompted ? 'Try again' : 'Grant permissions'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  if (showSettingsHint)
                    OutlinedButton.icon(
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Open system settings'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  if (canContinue) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => context.go('/onboarding/intake'),
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Continue'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermTile extends StatelessWidget {
  const _PermTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.blocked,
    required this.required,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final bool blocked;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = granted
        ? Colors.green.shade600
        : blocked
            ? scheme.error
            : scheme.onSurfaceVariant;
    final statusText = granted
        ? 'Allowed'
        : blocked
            ? 'Blocked'
            : 'Not granted';
    final statusIcon = granted
        ? Icons.check_circle
        : blocked
            ? Icons.block
            : Icons.radio_button_unchecked;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: scheme.onPrimaryContainer, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    if (required) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'REQUIRED',
                          style: TextStyle(
                            color: scheme.onPrimary,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
