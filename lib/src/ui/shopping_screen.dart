import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/shopping_list_engine.dart';
import '../models/enums.dart';
import '../state/app_state.dart';

class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final list = state.shoppingList;
    final grouped = ShoppingListEngine.groupByAisle(list);
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    notifier.regenerateShoppingList();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Shopping list updated from plan & events.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.refresh),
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
          child: list.items.isEmpty
              ? const Center(
                  child: Text('Your shopping list is empty. Tap Regenerate!'),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  children: [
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
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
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
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(item.displayName),
                              ),
                          ],
                        ),
                      ),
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
