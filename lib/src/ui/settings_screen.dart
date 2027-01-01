import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enums.dart';
import '../state/app_state.dart';
import 'manage_tags_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final settings = state.settings;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Cooking Defaults', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text('Household size'),
                subtitle: const Text(
                  'Default people for new meals & starting count for events.',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: settings.householdSize > 1
                          ? () => notifier.updateHouseholdSize(
                              settings.householdSize - 1,
                            )
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${settings.householdSize}',
                      style: theme.textTheme.titleMedium,
                    ),
                    IconButton(
                      onPressed: settings.householdSize < 20
                          ? () => notifier.updateHouseholdSize(
                              settings.householdSize + 1,
                            )
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Default appetite'),
                subtitle: Wrap(
                  spacing: 6,
                  children: [
                    for (final a in Appetite.values)
                      ChoiceChip(
                        label: Text(a.label),
                        selected: settings.defaultAppetite == a,
                        onSelected: (_) => notifier.updateDefaultAppetite(a),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Unit display'),
                subtitle: Wrap(
                  spacing: 6,
                  children: [
                    for (final u in UnitDisplay.values)
                      ChoiceChip(
                        label: Text(u.label),
                        selected: settings.unitDisplay == u,
                        onSelected: (_) => notifier.updateUnitDisplay(u),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Your Recipe Book', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Dishes recorded'),
                trailing: Text('${state.dishes.length}'),
              ),
              ListTile(
                leading: const Icon(Icons.kitchen_outlined),
                title: const Text('Ingredient library items'),
                trailing: Text('${state.ingredients.length}'),
              ),
              ListTile(
                leading: const Icon(Icons.celebration_outlined),
                title: const Text('Hosted events'),
                trailing: Text('${state.events.length}'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.label_outline),
                title: const Text('Manage tags'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${state.allTags.length}'),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ManageTagsScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Card(
          child: ListTile(
            leading: Icon(Icons.cloud_off_outlined),
            title: Text('Local Preview Mode'),
            subtitle: Text(
              'Using sample in-memory data. Connect Firebase to enable cloud sync across iPhone & Android.',
            ),
          ),
        ),
      ],
    );
  }
}
