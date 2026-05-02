import 'package:flutter/material.dart';

import '../utils/grouping_colors.dart';

/// Bottom-sheet swatch picker. Pops with:
///   - an `int` (0..paletteSize-1)  → user picked that swatch
///   - `-1`                          → reset to default
///   - `null`                        → dismissed without picking
class ColorPickerSheet extends StatelessWidget {
  const ColorPickerSheet({
    super.key,
    required this.moduleBase,
    required this.currentIndex,
    required this.isOverridden,
    this.disabledIndices = const {},
  });

  final String moduleBase;
  final int currentIndex;
  final bool isOverridden;

  /// Palette indices already used by other modules. Rendered dimmed and
  /// non-tappable so the user can't pick a colour another subject owns.
  final Set<int> disabledIndices;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withAlpha(60),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text('Pick a color',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    )),
            const SizedBox(height: 2),
            Text(
              moduleBase,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: List.generate(paletteSize, (i) {
                final selected = i == currentIndex;
                // Never disable the currently-selected swatch — the user must
                // be able to see what they're using.
                final disabled = !selected && disabledIndices.contains(i);
                return _Swatch(
                  bg: paletteBg(i),
                  accent: paletteAccent(i),
                  selected: selected,
                  disabled: disabled,
                  onTap: disabled ? null : () => Navigator.of(context).pop(i),
                );
              }),
            ),
            if (disabledIndices.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Faded colours are already used by another subject.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
              ),
            ],
            const SizedBox(height: 16),
            if (isOverridden)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(-1),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Reset to default'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.bg,
    required this.accent,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final Color bg;
  final Color accent;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final swatch = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bg, accent],
        ),
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? accent : Colors.transparent,
          width: 3,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: accent.withAlpha(90),
                  blurRadius: 10,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: selected
          ? const Icon(Icons.check, color: Colors.white, size: 24)
          : disabled
              ? const Icon(Icons.block, color: Colors.white, size: 18)
              : null,
    );

    if (disabled) {
      return Opacity(opacity: 0.35, child: swatch);
    }
    return GestureDetector(onTap: onTap, child: swatch);
  }
}
