import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/event_override.dart';
import '../../models/timetable_entry.dart';
import '../../providers/providers.dart';
import '../../utils/date_helpers.dart';
import '../../utils/grouping_colors.dart';
import '../../utils/intake_matcher.dart';
import '../../widgets/color_picker_sheet.dart';

class ClassDetailScreen extends ConsumerStatefulWidget {
  const ClassDetailScreen({super.key, required this.entry});
  final dynamic entry;

  @override
  ConsumerState<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends ConsumerState<ClassDetailScreen> {
  late TimetableEntry _entry;
  final _notesController = TextEditingController();
  bool _notesDirty = false;
  bool _savingNotes = false;

  // Edit state
  bool _editing = false;
  late TextEditingController _roomCtrl;
  late TextEditingController _lecturerCtrl;
  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  @override
  void initState() {
    super.initState();
    _entry = widget.entry as TimetableEntry;
    _resetPickersFromEntry();
    _loadNotesFromCalendar();
  }

  void _resetPickersFromEntry() {
    _roomCtrl = TextEditingController(text: _entry.room);
    _lecturerCtrl = TextEditingController(text: _entry.lecturerName);
    _date = _entry.date;
    // entry.startTime is UTC (parsed from "+08:00"). Add 8h to get
    // Malaysia wall-clock for the TimeOfDay picker.
    final myStart = _entry.startTime.toUtc().add(const Duration(hours: 8));
    final myEnd = _entry.endTime.toUtc().add(const Duration(hours: 8));
    _startTime = TimeOfDay(hour: myStart.hour, minute: myStart.minute);
    _endTime = TimeOfDay(hour: myEnd.hour, minute: myEnd.minute);
  }

  @override
  void dispose() {
    _notesController.dispose();
    _roomCtrl.dispose();
    _lecturerCtrl.dispose();
    super.dispose();
  }


  Future<void> _loadNotesFromCalendar() async {
    final settings = ref.read(settingsProvider);
    if (settings.calendarId.isEmpty) return;

    try {
      final notes = await ref
          .read(calendarServiceProvider)
          .readNotes(settings.calendarId, _entry.calendarEventId);
      if (notes != null && notes.isNotEmpty && mounted) {
        setState(() => _notesController.text = notes);
      }
    } catch (_) {}
  }

  Future<void> _saveNotes() async {
    final settings = ref.read(settingsProvider);
    if (settings.calendarId.isEmpty) return;

    setState(() => _savingNotes = true);
    try {
      await ref.read(calendarServiceProvider).updateNotes(
            settings.calendarId,
            _entry.calendarEventId,
            _notesController.text.trim(),
          );
      if (mounted) {
        setState(() {
          _notesDirty = false;
          _savingNotes = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notes saved to calendar'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _savingNotes = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    }
  }


  /// Look up the API-original entry from cache so we know which fields the
  /// user has actually changed. Without this, an already-overridden field
  /// would silently get dropped from the override on save.
  TimetableEntry _apiOriginal() {
    final storage = ref.read(storageServiceProvider);
    final cached = storage.loadCachedTimetable() ?? const [];
    for (final e in cached) {
      if (e.calendarEventId == _entry.overrideKey) return e;
    }
    // Fallback: if the cache lost it (rare — cleared cache, etc.) use the
    // entry we've got. Worst case the override stores some fields that
    // happen to equal current API values, which is harmless.
    return _entry;
  }

  bool get _isValidTimeRange {
    final startMin = _startTime.hour * 60 + _startTime.minute;
    final endMin = _endTime.hour * 60 + _endTime.minute;
    return endMin > startMin;
  }

  bool get _isDirtyVsCurrent {
    // Compare picker state to the entry as currently displayed, so the Save
    // button only lights up when the user actually changes something.
    final myStart = _entry.startTime.toUtc().add(const Duration(hours: 8));
    final myEnd = _entry.endTime.toUtc().add(const Duration(hours: 8));
    return _date.year != _entry.date.year ||
        _date.month != _entry.date.month ||
        _date.day != _entry.date.day ||
        _startTime.hour != myStart.hour ||
        _startTime.minute != myStart.minute ||
        _endTime.hour != myEnd.hour ||
        _endTime.minute != myEnd.minute ||
        _roomCtrl.text.trim() != _entry.room ||
        _lecturerCtrl.text.trim() != _entry.lecturerName;
  }

  Future<void> _saveOverride() async {
    if (!_isValidTimeRange) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time')),
      );
      return;
    }

    final api = _apiOriginal();
    final dateStr = DateFormat('yyyy-MM-dd').format(_date);
    final timeFromHuman = _formatHuman(_startTime);
    final timeToHuman = _formatHuman(_endTime);
    final timeFromIso = _formatIso(_date, _startTime);
    final timeToIso = _formatIso(_date, _endTime);
    final room = _roomCtrl.text.trim();
    final lecturer = _lecturerCtrl.text.trim();

    final override = EventOverride(
      datestampIso: dateStr != api.datestampIso ? dateStr : null,
      timeFrom: timeFromHuman != api.timeFrom ? timeFromHuman : null,
      timeTo: timeToHuman != api.timeTo ? timeToHuman : null,
      timeFromIso: timeFromIso != api.timeFromIso ? timeFromIso : null,
      timeToIso: timeToIso != api.timeToIso ? timeToIso : null,
      room: room != api.room ? room : null,
      lecturerName: lecturer != api.lecturerName ? lecturer : null,
      createdAt: DateTime.now(),
    );

    await ref
        .read(settingsProvider.notifier)
        .setEventOverride(_entry.overrideKey, override.isEmpty ? null : override);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(override.isEmpty
            ? 'Reset to APU\'s version'
            : 'Saved your edit'),
        duration: const Duration(seconds: 1),
      ),
    );
    // Pop back so the home screen rebuilds with the new override applied.
    Navigator.of(context).pop();
  }

  Future<void> _resetOverride() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset to APU\'s version?'),
        content: const Text(
          'This will discard your edits to date/time/room/lecturer for this class and use APU\'s data again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref
        .read(settingsProvider.notifier)
        .setEventOverride(_entry.overrideKey, null);

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String _formatHuman(TimeOfDay t) {
    final dt = DateTime(2000, 1, 1, t.hour, t.minute);
    return DateFormat('hh:mm a').format(dt).toUpperCase();
  }

  String _formatIso(DateTime date, TimeOfDay t) {
    final yyyy = date.year.toString().padLeft(4, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    final hh = t.hour.toString().padLeft(2, '0');
    final min = t.minute.toString().padLeft(2, '0');
    return '$yyyy-$mm-${dd}T$hh:$min:00+08:00';
  }


  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final overrides = ref.watch(settingsProvider).moduleColorOverrides;
    final accent = moduleAccentColor(_entry.modId, overrides);
    final bg = moduleCardBg(_entry.modId, overrides);
    final type = classType(_entry.modId);
    final dayFormat = DateFormat('EEEE, d MMMM yyyy');

    return Scaffold(
      backgroundColor: scheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: accent,
            foregroundColor: Colors.white,
            title: Text(
              _entry.modId,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.palette_outlined),
                tooltip: 'Pick color',
                onPressed: _pickColor,
              ),
              IconButton(
                icon: Icon(_editing ? Icons.close : Icons.edit_outlined),
                tooltip: _editing ? 'Cancel edit' : 'Edit details',
                onPressed: () {
                  setState(() {
                    if (_editing) {
                      // Cancel — reset pickers to current entry state.
                      _resetPickersFromEntry();
                    }
                    _editing = !_editing;
                  });
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, accent.withAlpha(180)],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 80, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (type.isNotEmpty) _HeaderChip(label: type),
                        if (_entry.isOverridden)
                          const _HeaderChip(
                            label: 'EDITED',
                            icon: Icons.edit_calendar_outlined,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _entry.modId,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _entry.moduleName,
                      style: TextStyle(
                        color: Colors.white.withAlpha(210),
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailCard(
                    children: [
                      _editing
                          ? _TappableInfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: 'Date',
                              value: dayFormat.format(_date),
                              accent: accent,
                              onTap: _pickDate,
                            )
                          : _InfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: 'Date',
                              value: dayFormat.format(_entry.date),
                              accent: accent,
                            ),
                      const Divider(height: 20),
                      _editing
                          ? _TappableInfoRow(
                              icon: Icons.schedule_outlined,
                              label: 'Time',
                              value:
                                  '${_startTime.format(context)} — ${_endTime.format(context)}',
                              accent: accent,
                              onTap: _pickTime,
                              warning: _isValidTimeRange
                                  ? null
                                  : 'End must be after start',
                            )
                          : _InfoRow(
                              icon: Icons.schedule_outlined,
                              label: 'Time',
                              value: '${_entry.timeFrom} — ${_entry.timeTo}',
                              accent: accent,
                            ),
                      const Divider(height: 20),
                      _InfoRow(
                        icon: Icons.timelapse_outlined,
                        label: 'Duration',
                        value: durationLabel(_entry.startTime, _entry.endTime),
                        accent: accent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _DetailCard(
                    children: [
                      _editing
                          ? _EditableInfoRow(
                              icon: Icons.meeting_room_outlined,
                              label: 'Room',
                              controller: _roomCtrl,
                              accent: accent,
                              onChanged: () => setState(() {}),
                            )
                          : _InfoRow(
                              icon: Icons.meeting_room_outlined,
                              label: 'Room',
                              value: _entry.room,
                              accent: accent,
                            ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _DetailCard(
                    children: [
                      _editing
                          ? _EditableInfoRow(
                              icon: Icons.person_outline,
                              label: 'Lecturer',
                              controller: _lecturerCtrl,
                              accent: accent,
                              onChanged: () => setState(() {}),
                            )
                          : _InfoRow(
                              icon: Icons.person_outline,
                              label: 'Lecturer',
                              value: _entry.lecturerName.isEmpty
                                  ? '—'
                                  : _entry.lecturerName,
                              accent: accent,
                            ),
                      const Divider(height: 20),
                      _InfoRow(
                        icon: Icons.group_outlined,
                        label: 'Group',
                        value: _entry.grouping,
                        accent: accent,
                      ),
                      const Divider(height: 20),
                      _InfoRow(
                        icon: Icons.school_outlined,
                        label: 'Intake',
                        value: _entry.intake,
                        accent: accent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_editing) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 14, color: accent.withAlpha(180)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tap date / time to pick. Type to change room or lecturer.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                  fontStyle: FontStyle.italic),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (_isDirtyVsCurrent && _isValidTimeRange)
                                ? _saveOverride
                                : null,
                            icon: const Icon(Icons.save_outlined, size: 16),
                            label: const Text('Save edit'),
                            style: FilledButton.styleFrom(
                              backgroundColor: accent,
                            ),
                          ),
                        ),
                        if (_entry.isOverridden) ...[
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _resetOverride,
                            icon: const Icon(Icons.restore, size: 16),
                            label: const Text('Reset'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  _SectionLabel('Notes', accent: accent),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: bg.withAlpha(80),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent.withAlpha(40)),
                    ),
                    child: TextField(
                      controller: _notesController,
                      maxLines: 5,
                      minLines: 3,
                      onChanged: (_) => setState(() => _notesDirty = true),
                      decoration: InputDecoration(
                        hintText: 'Add notes for this class…',
                        hintStyle: TextStyle(
                          color: scheme.onSurfaceVariant.withAlpha(120),
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(14),
                      ),
                      style: TextStyle(fontSize: 14, color: scheme.onSurface),
                    ),
                  ),
                  if (_notesDirty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _savingNotes ? null : _saveNotes,
                          icon: _savingNotes
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.save_outlined, size: 16),
                          label: Text(
                              _savingNotes ? 'Saving…' : 'Save notes to calendar'),
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                          ),
                        ),
                      ),
                    ),
                  if (!_notesDirty && _notesController.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline,
                              size: 13, color: Colors.green.shade600),
                          const SizedBox(width: 4),
                          Text(
                            'Synced with calendar',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.green.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }


  /// Palette indices currently used by the user's *other* modules. Used to
  /// fade out colours another subject already owns so two subjects can't
  /// silently share the same swatch.
  Set<int> _otherModuleColorIndices(
      String currentBase, Map<String, int> overrides) {
    final settings = ref.read(settingsProvider);
    final cached = ref.read(storageServiceProvider).loadCachedTimetable() ?? const [];

    final bases = <String>{};
    for (final e in cached) {
      if (!intakeMatches(e.intake, settings.intake)) continue;
      if (settings.selectedGroupings.isNotEmpty &&
          !settings.selectedGroupings.contains(e.grouping.toUpperCase())) {
        continue;
      }
      final base = moduleBaseName(e.modId);
      if (base == currentBase) continue;
      bases.add(base);
    }

    return {
      for (final b in bases) colorIndexFor(b, overrides),
    };
  }

  Future<void> _pickColor() async {
    final settings = ref.read(settingsProvider);
    final overrides = settings.moduleColorOverrides;
    final base = moduleBaseName(_entry.modId);
    final isOverridden = overrides.containsKey(base);
    final currentIndex = colorIndexFor(_entry.modId, overrides);
    final disabled = _otherModuleColorIndices(base, overrides);

    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ColorPickerSheet(
        moduleBase: base,
        currentIndex: currentIndex,
        isOverridden: isOverridden,
        disabledIndices: disabled,
      ),
    );

    if (picked == null) return;

    final next = Map<String, int>.from(overrides);
    if (picked == -1) {
      next.remove(base);
    } else {
      next[base] = picked;
    }
    await ref
        .read(settingsProvider.notifier)
        .update(settings.copyWith(moduleColorOverrides: next));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final start = await showTimePicker(
      context: context,
      initialTime: _startTime,
      helpText: 'START TIME',
    );
    if (start == null || !mounted) return;

    final end = await showTimePicker(
      context: context,
      initialTime: _endTime,
      helpText: 'END TIME',
    );
    if (end != null && mounted) {
      setState(() {
        _startTime = start;
        _endTime = end;
      });
    }
  }
}


class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(children: children),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        _IconBox(icon: icon, accent: accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 1),
              Text(value,
                  style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2),
            ],
          ),
        ),
      ],
    );
  }
}

class _TappableInfoRow extends StatelessWidget {
  const _TappableInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
    this.warning,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;
  final String? warning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            _IconBox(icon: icon, accent: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 1),
                  Text(value,
                      style: TextStyle(
                          fontSize: 14,
                          color: accent,
                          fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2),
                  if (warning != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        warning!,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.red.shade400,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.edit_calendar_outlined,
                size: 14, color: accent.withAlpha(160)),
          ],
        ),
      ),
    );
  }
}

class _EditableInfoRow extends StatelessWidget {
  const _EditableInfoRow({
    required this.icon,
    required this.label,
    required this.controller,
    required this.accent,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final TextEditingController controller;
  final Color accent;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        _IconBox(icon: icon, accent: accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500)),
              TextField(
                controller: controller,
                onChanged: (_) => onChanged(),
                style: TextStyle(
                    fontSize: 14,
                    color: accent,
                    fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  isDense: true,
                  border: UnderlineInputBorder(
                    borderSide: BorderSide(color: accent.withAlpha(60)),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: accent),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, required this.accent});
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: accent.withAlpha(25),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: accent),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label, {required this.accent});
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.label, this.icon});
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(50),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 11),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
