import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';

class ManageTagsScreen extends ConsumerStatefulWidget {
  const ManageTagsScreen({super.key});

  @override
  ConsumerState<ManageTagsScreen> createState() => _ManageTagsScreenState();
}

class _ManageTagsScreenState extends ConsumerState<ManageTagsScreen> {
  final _newTagCtrl = TextEditingController();

  @override
  void dispose() {
    _newTagCtrl.dispose();
    super.dispose();
  }

  void _addTag() {
    final tag = _newTagCtrl.text.trim();
    if (tag.isEmpty) return;
    ref.read(appStateProvider.notifier).addTag(tag);
    _newTagCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tags = state.allTags.toList()..sort();
    final theme = Theme.of(context);

    final counts = <String, int>{};
    for (final dish in state.dishes) {
      for (final tag in dish.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Tags')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: TextField(
                      controller: _newTagCtrl,
                      onSubmitted: (_) => _addTag(),
                      textAlignVertical: TextAlignVertical.center,
                      decoration: InputDecoration(
                        hintText: 'Add a new tag (e.g., kid-friendly)',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: _addTag,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: tags.isEmpty
                ? const Center(child: Text('No tags yet. Add one above!'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: tags.length,
                    itemBuilder: (context, index) {
                      final tag = tags[index];
                      final count = counts[tag] ?? 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            Icons.label_outline,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text('#$tag'),
                          subtitle: Text(
                            count == 1 ? '1 dish' : '$count dishes',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Rename tag',
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () =>
                                    _showRenameDialog(context, tag, notifier),
                              ),
                              IconButton(
                                tooltip: 'Delete tag',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                ),
                                onPressed: () => _showDeleteDialog(
                                  context,
                                  tag,
                                  count,
                                  notifier,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showRenameDialog(
    BuildContext context,
    String oldTag,
    AppStateNotifier notifier,
  ) {
    final ctrl = TextEditingController(text: oldTag);
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename Tag'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'New tag name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) {
            notifier.renameTag(oldTag, v);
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
              notifier.renameTag(oldTag, ctrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    String tag,
    int count,
    AppStateNotifier notifier,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete "#$tag"?'),
        content: Text(
          count == 0
              ? 'This tag is not used on any dish.'
              : 'This will remove "#$tag" from $count ${count == 1 ? 'dish' : 'dishes'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              notifier.deleteTag(tag);
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
