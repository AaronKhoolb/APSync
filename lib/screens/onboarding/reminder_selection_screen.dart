import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../background_worker.dart';
import '../../providers/providers.dart';

class ReminderSelectionScreen extends ConsumerStatefulWidget {
  const ReminderSelectionScreen({super.key});

  @override
  ConsumerState<ReminderSelectionScreen> createState() =>
      _ReminderSelectionScreenState();
}

class _ReminderSelectionScreenState
    extends ConsumerState<ReminderSelectionScreen> {
  final Set<int> _selected = {15};
  bool _finishing = false;

  static const _options = <({int minutes, String label, String? note})>[
    (minutes: 5, label: '5 minutes before', note: null),
    (minutes: 10, label: '10 minutes before', note: null),
    (minutes: 15, label: '15 minutes before', note: 'Recommended'),
    (minutes: 30, label: '30 minutes before', note: null),
    (minutes: 60, label: '1 hour before', note: null),
    (minutes: 120, label: '2 hours before', note: null),
    (minutes: 1440, label: '1 day before', note: null),
    (minutes: 2880, label: '2 days before', note: null),
    (minutes: 10080, label: '1 week before', note: null),
  ];

  bool get _isOff => _selected.isEmpty;

  void _toggle(int m) {
    setState(() {
      if (_selected.contains(m)) {
        _selected.remove(m);
      } else {
        _selected.add(m);
      }
    });
  }

  void _setOff() {
    setState(_selected.clear);
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);

    final notifier = ref.read(settingsProvider.notifier);
    final settings = ref.read(settingsProvider);
    final list = _selected.toList()..sort();
    await notifier.update(settings.copyWith(reminderMinutes: list));

    final storage = ref.read(storageServiceProvider);
    await storage.setOnboardingDone();
    await registerBackgroundSync();

    ref.read(syncProvider.notifier).run();
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Class reminders')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'How early should your calendar remind you?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pick one or more — your phone will send an alert at each selected time before class. You can change this anytime in Settings.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _OptionTile(
                        label: 'Off',
                        selected: _isOff,
                        onTap: _setOff,
                      ),
                    ),
                    ..._options.map((opt) {
                      final isSelected = _selected.contains(opt.minutes);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _OptionTile(
                          label: opt.label,
                          note: opt.note,
                          selected: isSelected,
                          onTap: () => _toggle(opt.minutes),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: FilledButton.icon(
                onPressed: _finishing ? null : _finish,
                icon: _finishing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.sync),
                label: const Text('Finish & sync'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.note,
  });

  final String label;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? scheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_box : Icons.check_box_outline_blank,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
                ),
              ),
            ),
            if (note != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  note!,
                  style: TextStyle(
                    color: scheme.onPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
