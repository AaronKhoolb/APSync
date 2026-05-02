import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';

class IntakeSelectionScreen extends ConsumerStatefulWidget {
  const IntakeSelectionScreen({super.key});

  @override
  ConsumerState<IntakeSelectionScreen> createState() =>
      _IntakeSelectionScreenState();
}

class _IntakeSelectionScreenState extends ConsumerState<IntakeSelectionScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final intakesAsync = ref.watch(intakeListProvider);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select your intake'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search intake (e.g. APD2F)',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toUpperCase()),
            ),
          ),
        ),
      ),
      body: intakesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(message: e.toString()),
        data: (intakes) {
          final filtered = _query.isEmpty
              ? intakes
              : intakes.where((i) => i.contains(_query)).toList();

          if (filtered.isEmpty) {
            return const Center(child: Text('No intakes found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final intake = filtered[index];
              final isSelected = intake == settings.intake;
              return ListTile(
                title: Text(intake),
                trailing: isSelected
                    ? Icon(Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () async {
                  await ref
                      .read(settingsProvider.notifier)
                      .update(settings.copyWith(
                        intake: intake,
                        selectedGroupings: {},
                      ));
                  if (context.mounted) {
                    context.go('/onboarding/grouping');
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_outlined,
                size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            const Text('Could not load timetable data.',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(message,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
