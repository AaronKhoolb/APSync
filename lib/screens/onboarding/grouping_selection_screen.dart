import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';

class GroupingSelectionScreen extends ConsumerWidget {
  const GroupingSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final groupingsAsync =
        ref.watch(groupingsForIntakeProvider(settings.intake));
    final selected = settings.selectedGroupings;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select your groups'),
            Text(
              settings.intake,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ],
        ),
      ),
      body: groupingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Center(child: Text('Error loading groups: $e')),
        data: (groupings) {
          if (groupings.isEmpty) {
            return const Center(child: Text('No groups found for this intake.'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        'Tick every group you attend.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    const Divider(height: 1),
                    ...groupings.map((g) {
                      final isSelected = selected.contains(g);
                      return CheckboxListTile(
                        value: isSelected,
                        title: Text(g),
                        subtitle: Text(_groupingDescription(g)),
                        onChanged: (checked) {
                          final newSet = Set<String>.from(selected);
                          if (checked == true) {
                            newSet.add(g);
                          } else {
                            newSet.remove(g);
                          }
                          ref
                              .read(settingsProvider.notifier)
                              .update(settings.copyWith(selectedGroupings: newSet));
                        },
                      );
                    }),
                    const Divider(height: 1),
                    _LegendSection(),
                  ],
                ),
              ),
              _BottomBar(canContinue: selected.isNotEmpty),
            ],
          );
        },
      ),
    );
  }

  String _groupingDescription(String g) => switch (g.toUpperCase()) {
        'L' => 'Lecture — full cohort',
        'T' => 'Tutorial',
        'G1' => 'Tutorial Group 1',
        'G2' => 'Tutorial Group 2',
        'G3' => 'Tutorial Group 3',
        'G4' => 'Tutorial Group 4',
        'LAB' => 'Computer Lab',
        'LAB 1' || 'LAB1' => 'Computer Lab Group 1',
        'LAB 2' || 'LAB2' => 'Computer Lab Group 2',
        'LAB 3' || 'LAB3' => 'Computer Lab Group 3',
        'B' => 'Buffer Week',
        'R' => 'Revision Week',
        _ => g,
      };
}

class _LegendSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Not sure?',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            'Select L (Lecture) + your specific Tutorial/Lab group. '
            'If in doubt, check your APSpace timetable first.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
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
          onPressed: canContinue ? () => _onContinue(context, ref) : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          child: const Text('Continue'),
        ),
      ),
    );
  }

  Future<void> _onContinue(BuildContext context, WidgetRef ref) async {
    if (kIsWeb) {
      await ref.read(storageServiceProvider).setOnboardingDone();
      if (context.mounted) context.go('/home');
      return;
    }
    context.go('/onboarding/calendar');
  }
}
