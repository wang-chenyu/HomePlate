import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/shopping_list_engine.dart';
import '../models/enums.dart';
import '../state/app_state.dart';

class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key});

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  bool _includePlan = true;
  bool _includeEvents = true;

  void _rebuild(AppStateNotifier notifier) {
    notifier.regenerateShoppingList(
      includePlan: _includePlan,
      includeEvents: _includeEvents,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final list = state.shoppingList;
    final grouped = ShoppingListEngine.groupByAisle(list);
    final theme = Theme.of(context);

    final now = DateTime.now();
    final activePlan = state.planEntries.where((e) => !e.isDone).toList();
    final upcomingEvents =
        state.events.where((e) => !e.serveAt.isBefore(now)).toList()
          ..sort((a, b) => a.serveAt.compareTo(b.serveAt));

    final nonStapleItems = list.items.where((i) => !i.isPantryStaple).toList();
    final checkedCount = nonStapleItems.where((i) => i.isChecked).length;

    final planDishNames = [
      for (final p in activePlan)
        if (state.dishesById[p.dishId] != null) state.dishesById[p.dishId]!.name,
    ];
    final eventSummaries = [
      for (final ev in upcomingEvents)
        '${ev.name} (${ev.guestCount} people, ${ev.dishes.length} dishes)',
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    _rebuild(notifier);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Shopping list refreshed.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Regenerate'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Add manual item',
                onPressed: () => _showAddManualDialog(context, notifier),
                icon: const Icon(Icons.add),
              ),
              IconButton.filledTonal(
                tooltip: 'Share as text',
                onPressed: () => _showShareDialog(context, list),
                icon: const Icon(Icons.ios_share),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              // Clear "Built from" source card
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Built from',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (nonStapleItems.isNotEmpty)
                            Text(
                              '$checkedCount / ${nonStapleItems.length} checked',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FilterChip(
                            avatar: const Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                            ),
                            label: Text('Plan & To Cook (${activePlan.length})'),
                            selected: _includePlan,
                            onSelected: (v) {
                              setState(() => _includePlan = v);
                              _rebuild(notifier);
                            },
                          ),
                          FilterChip(
                            avatar: const Icon(
                              Icons.celebration_outlined,
                              size: 16,
                            ),
                            label: Text(
                              'Upcoming Events (${upcomingEvents.length})',
                            ),
                            selected: _includeEvents,
                            onSelected: (v) {
                              setState(() => _includeEvents = v);
                              _rebuild(notifier);
                            },
                          ),
                        ],
                      ),
                      if (_includePlan && planDishNames.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Plan: ${planDishNames.join(', ')}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (_includeEvents && eventSummaries.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Events: ${eventSummaries.join(' · ')}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (!_includePlan && !_includeEvents) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Turn on Plan or Events above to populate this list.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              if (list.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No items to buy. Turn on a source above or tap + to add an item.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else ...[
                for (final aisle in Aisle.values) ...[
                  if ((grouped.byAisle[aisle] ?? const []).isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 4),
                      child: Text(
                        aisle.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    Card(
                      child: Column(
                        children: [
                          for (final item in grouped.byAisle[aisle]!)
                            CheckboxListTile(
                              value: item.isChecked,
                              onChanged: (_) =>
                                  notifier.toggleShoppingItem(item.id),
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(
                                item.displayName,
                                style: TextStyle(
                                  decoration: item.isChecked
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: item.sourceDishNames.isEmpty
                                  ? (item.isManual
                                        ? const Text('Manual item')
                                        : null)
                                  : Text(item.sourceDishNames.join(', ')),
                              secondary: Text(
                                ShoppingListEngine.formatAmounts(item),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
                if (grouped.staples.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: ExpansionTile(
                      title: Text(
                        'You probably have these (${grouped.staples.length})',
                      ),
                      children: [
                        for (final item in grouped.staples)
                          CheckboxListTile(
                            value: item.isChecked,
                            onChanged: (_) =>
                                notifier.toggleShoppingItem(item.id),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(item.displayName),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showAddManualDialog(BuildContext context, AppStateNotifier notifier) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add item'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g., Paper towels',
          ),
          onSubmitted: (v) {
            notifier.addManualShoppingItem(v);
            Navigator.of(context).pop();
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              notifier.addManualShoppingItem(ctrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showShareDialog(BuildContext context, dynamic list) {
    final text = ShoppingListEngine.formatAsPlainText(list);
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Share Shopping List'),
        content: SingleChildScrollView(child: SelectableText(text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied to clipboard.')),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
          ),
        ],
      ),
    );
  }
}
