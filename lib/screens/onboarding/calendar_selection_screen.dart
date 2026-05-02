import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../background_worker.dart';
import '../../providers/providers.dart';

class CalendarSelectionScreen extends ConsumerStatefulWidget {
  const CalendarSelectionScreen({super.key});

  @override
  ConsumerState<CalendarSelectionScreen> createState() =>
      _CalendarSelectionScreenState();
}

class _CalendarSelectionScreenState
    extends ConsumerState<CalendarSelectionScreen> with WidgetsBindingObserver {
  List<Calendar>? _calendars;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadCalendars();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When user returns from Settings app, re-check
    if (state == AppLifecycleState.resumed) {
      _loadCalendars();
    }
  }

  Future<void> _loadCalendars() async {
    if (mounted) setState(() => _loading = true);
    final calendars =
        await ref.read(calendarServiceProvider).requestAndFetchCalendars();
    if (!mounted) return;
    setState(() {
      _calendars = _filterCalendars(calendars);
      _loading = false;
    });
  }

  /// Filter out duplicate APSync calendars and hide them if real calendars exist.
  List<Calendar> _filterCalendars(List<Calendar> calendars) {
    final realCalendars = <Calendar>[];
    Calendar? firstApSyncCal;

    for (final cal in calendars) {
      final isApSyncDeviceCal =
          cal.name == 'APSync' && cal.accountName == 'Device Calendar';
      if (isApSyncDeviceCal) {
        firstApSyncCal ??= cal;
      } else {
        realCalendars.add(cal);
      }
    }

    if (realCalendars.isNotEmpty) return realCalendars;
    if (firstApSyncCal != null) return [firstApSyncCal];
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Choose a calendar')),
      body: _buildBody(context, settings),
    );
  }

  Widget _buildBody(BuildContext context, settings) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final calendars = _calendars;
    if (calendars == null || calendars.isEmpty) {
      return _NoCalendarsView(
        onRetry: _loadCalendars,
        onOpenSettings: () =>
            ref.read(permissionServiceProvider).openSettings(),
      );
    }

    // Group calendars by account for clarity
    final grouped = <String, List<Calendar>>{};
    for (final cal in calendars) {
      final account = cal.accountName ?? 'Local';
      grouped.putIfAbsent(account, () => []).add(cal);
    }
    final accounts = grouped.keys.toList()..sort();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            'Classes will be written to the selected calendar. '
            'A dedicated calendar makes it easy to remove all events at once.\n\n'
            'To add a Google or Outlook account, open Android Settings → Accounts → Add account.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.builder(
            itemCount: accounts.length,
            itemBuilder: (context, i) {
              final account = accounts[i];
              final cals = grouped[account]!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      account,
                      style:
                          Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...cals.map((cal) {
                    final isSelected = cal.id == settings.calendarId;
                    return ListTile(
                      leading: _CalendarDot(color: _calColor(cal)),
                      title: Text(cal.name ?? 'Unknown'),
                      trailing: isSelected
                          ? Icon(Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary)
                          : const Icon(Icons.radio_button_unchecked,
                              color: Colors.grey),
                      onTap: () => ref
                          .read(settingsProvider.notifier)
                          .update(settings.copyWith(
                            calendarId: cal.id,
                            calendarName: cal.name ?? '',
                          )),
                    );
                  }),
                ],
              );
            },
          ),
        ),
        _BottomBar(canContinue: settings.calendarId.isNotEmpty),
      ],
    );
  }

  Color _calColor(Calendar cal) {
    if (cal.color == null) return Colors.blue;
    return Color(cal.color!);
  }
}

class _CalendarDot extends StatelessWidget {
  const _CalendarDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _NoCalendarsView extends StatelessWidget {
  const _NoCalendarsView({
    required this.onRetry,
    required this.onOpenSettings,
  });
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            const Text(
              'No calendars found',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Either calendar permission is blocked, or this device has no calendar account yet. "
              "Open Android Settings → Accounts to add Google/Outlook, or check APSync's permissions.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Open settings'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  const _BottomBar({required this.canContinue});
  final bool canContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: canContinue
              ? () async {
                  // Notification permission was already requested during the
                  // dedicated Permissions step — no need to ask again here.
                  final storage = ref.read(storageServiceProvider);
                  final sync = ref.read(syncProvider.notifier);

                  await storage.setOnboardingDone();
                  await registerBackgroundSync();

                  // Kick off first sync immediately
                  sync.run();
                  if (context.mounted) context.go('/home');
                }
              : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          child: const Text('Finish & sync'),
        ),
      ),
    );
  }
}
