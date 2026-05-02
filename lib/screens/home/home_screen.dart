import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/timetable_entry.dart';
import '../../providers/providers.dart';
import '../../utils/date_helpers.dart';
import '../../utils/ui_scale.dart';
import '../../widgets/class_card.dart';
import '../../widgets/sync_status_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime? _selectedWeekStart;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final timetableAsync = ref.watch(userTimetableProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My Timetable'),
            Text(
              settings.intake.isEmpty ? 'No intake selected' : settings.intake,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(timetableFetchProvider);
          if (!kIsWeb) {
            await ref.read(syncProvider.notifier).run();
          }
        },
        child: Column(
          children: [
            if (!kIsWeb) const SyncStatusBar(),
            Expanded(
              child: timetableAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => _ErrorView(
                    onRetry: () => ref.invalidate(timetableFetchProvider)),
                data: (entries) {
                  if (entries.isEmpty) {
                    return _EmptyView(intake: settings.intake);
                  }
                  return _buildWeekView(context, entries);
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: timetableAsync.maybeWhen(
        data: (entries) => entries.isEmpty ? null : _todayFab(entries),
        orElse: () => null,
      ),
    );
  }

  Widget? _todayFab(List<TimetableEntry> entries) {
    final today = _mondayOf(DateTime.now());
    final weekStarts = _getWeekStarts(entries);
    if (!weekStarts.contains(today)) return null;
    if (_selectedWeekStart == today) return null;

    return FloatingActionButton.extended(
      heroTag: 'home-today-fab',
      onPressed: () => setState(() => _selectedWeekStart = today),
      icon: const Icon(Icons.today),
      label: const Text('Today'),
    );
  }

  Widget _buildWeekView(BuildContext context, List<TimetableEntry> entries) {
    final weekStarts = _getWeekStarts(entries);
    if (weekStarts.isEmpty) return _EmptyView(intake: '');

    final now = DateTime.now();
    final currentWeekStart = _mondayOf(now);
    _selectedWeekStart ??= weekStarts.contains(currentWeekStart)
        ? currentWeekStart
        : weekStarts.first;

    final weekEnd = _selectedWeekStart!.add(const Duration(days: 7));
    final filtered = entries
        .where((e) =>
            !e.date.isBefore(_selectedWeekStart!) && e.date.isBefore(weekEnd))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Column(
      children: [
        _WeekSelector(
          weeks: weekStarts,
          selected: _selectedWeekStart!,
          onChanged: (w) => setState(() => _selectedWeekStart = w),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const _NoClassesThisWeek()
              : _TimetableList(entries: filtered),
        ),
      ],
    );
  }

  List<DateTime> _getWeekStarts(List<TimetableEntry> entries) {
    final starts = <DateTime>{};
    for (final e in entries) {
      starts.add(_mondayOf(e.date));
    }
    return starts.toList()..sort();
  }

  DateTime _mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }
}

class _NoClassesThisWeek extends StatelessWidget {
  const _NoClassesThisWeek();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.beach_access_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            const Text('No classes this week',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Enjoy the break.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _WeekSelector extends StatelessWidget {
  const _WeekSelector({
    required this.weeks,
    required this.selected,
    required this.onChanged,
  });
  final List<DateTime> weeks;
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scale = UiScale.withText(context);

    return Container(
      height: 54 * scale,
      color: scheme.surfaceContainerLow,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8 * scale),
        itemCount: weeks.length,
        separatorBuilder: (_, i) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final week = weeks[i];
          final isSelected = week == selected;
          final isCurrentWeek = _isSameWeek(week, DateTime.now());
          final label = _weekLabel(week, isCurrentWeek);

          return ChoiceChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) => onChanged(week),
            avatar: isCurrentWeek && !isSelected
                ? Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  )
                : null,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
            visualDensity: VisualDensity.compact,
          );
        },
      ),
    );
  }

  String _weekLabel(DateTime week, bool isCurrent) {
    final fmt = formatDate(week).split(' ');
    final dayMonth = '${fmt[0]} ${fmt[1]}';
    return isCurrent ? 'This week ($dayMonth)' : dayMonth;
  }

  bool _isSameWeek(DateTime weekStart, DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return monday == weekStart;
  }
}

class _TimetableList extends StatelessWidget {
  const _TimetableList({required this.entries});
  final List<TimetableEntry> entries;

  @override
  Widget build(BuildContext context) {
    final grouped = groupByDate(entries, (e) => e.date);
    final sortedDates = grouped.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: sortedDates.length,
      itemBuilder: (context, i) {
        final dateKey = sortedDates[i];
        final dayEntries = grouped[dateKey]!;
        final date = DateTime.parse(dateKey);
        final isToday = _isToday(date);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DateHeader(date: date, isToday: isToday),
            ...dayEntries.map(
              (e) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: ClassCard(
                  entry: e,
                  onTap: () => context.push('/home/detail', extra: e),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date, required this.isToday});
  final DateTime date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          if (isToday)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Today',
                style: TextStyle(
                  color: scheme.onPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Text(
            formatDay(date),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isToday ? scheme.primary : null,
                ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.intake});
  final String intake;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_available_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            const Text('No classes this week',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              intake.isEmpty
                  ? 'Go to settings to select your intake.'
                  : 'The API has no data for $intake right now.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off_outlined,
              size: 48, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          const Text('Could not load timetable'),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
