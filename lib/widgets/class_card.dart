import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/timetable_entry.dart';
import '../providers/providers.dart';
import '../utils/date_helpers.dart';
import '../utils/grouping_colors.dart';

class ClassCard extends ConsumerWidget {
  const ClassCard({super.key, required this.entry, this.onTap});

  final TimetableEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overrides = ref.watch(settingsProvider).moduleColorOverrides;
    final gradient = moduleCardGradient(entry.modId, overrides);
    final fg = moduleCardFg(entry.modId, overrides);
    final accent = moduleAccentColor(entry.modId, overrides);
    final type = classType(entry.modId);
    final ts = MediaQuery.textScalerOf(context);
    // Scale fixed sizes proportionally with text scaler
    final scale = ts.scale(1.0).clamp(0.85, 1.6);

    return Card(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(gradient: gradient),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(14 * scale),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Accent strip
                Container(
                  width: 4,
                  height: 56 * scale,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                SizedBox(width: 12 * scale),
                // Time column
                SizedBox(
                  width: 64 * scale,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatTime(entry.startTime),
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        formatTime(entry.endTime),
                        style:
                            TextStyle(color: fg.withAlpha(160), fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        durationLabel(entry.startTime, entry.endTime),
                        style:
                            TextStyle(color: fg.withAlpha(140), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10 * scale),
                // Details column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            entry.modId,
                            style: TextStyle(
                              color: fg,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          if (type.isNotEmpty)
                            _TypeChip(label: type, accent: accent),
                          if (entry.isOverridden)
                            Tooltip(
                              message: 'You edited this class',
                              child: Icon(
                                Icons.edit_calendar_outlined,
                                size: 14,
                                color: fg.withAlpha(180),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.moduleName,
                        style: TextStyle(color: fg.withAlpha(180), fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      _IconRow(
                        icon: Icons.location_on_outlined,
                        label: entry.location.toUpperCase() == 'APU CAMPUS'
                            ? entry.room
                            : '${entry.room} · ${entry.location}',
                        color: fg,
                      ),
                      const SizedBox(height: 2),
                      _IconRow(
                        icon: Icons.person_outline,
                        label: entry.lecturerName.isEmpty
                            ? '—'
                            : entry.lecturerName,
                        color: fg,
                      ),
                    ],
                  ),
                ),
                // Chevron hint
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Icon(Icons.chevron_right,
                      size: 16, color: fg.withAlpha(100)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.accent});
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withAlpha(30),
        border: Border.all(color: accent.withAlpha(80), width: 1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

class _IconRow extends StatelessWidget {
  const _IconRow({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 13, color: color.withAlpha(160)),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: color.withAlpha(160), fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
