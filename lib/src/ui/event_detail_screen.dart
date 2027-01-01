import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/portion_engine.dart';
import '../domain/search_index.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'dish_detail_screen.dart';
import 'recipes_screen.dart';

String formatEventDateTime(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year} · $hh:$mm';
}

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final event = state.events.where((e) => e.id == eventId).firstOrNull;

    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Event not found.')),
      );
    }

    final isPast = event.serveAt.isBefore(DateTime.now());
    final portions = PortionEngine.calculateEventPortions(
      people: event.guestCount,
      appetite: event.appetite,
      eventDishes: event.dishes,
      dishesById: state.dishesById,
    );
    final summary = PortionEngine.courseSummary(event.dishes);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(event.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'reuse') {
                final newId = notifier.duplicateEvent(event.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Reused "${event.name}" as a new upcoming event.',
                    ),
                  ),
                );
                if (newId.isNotEmpty) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => EventDetailScreen(eventId: newId),
                    ),
                  );
                }
              } else if (value == 'notes') {
                _showPostNotesDialog(context, event, notifier);
              } else if (value == 'delete') {
                notifier.deleteEvent(event.id);
                Navigator.of(context).pop();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'reuse',
                child: Text('Reuse as new event'),
              ),
              PopupMenuItem(
                value: 'notes',
                child: Text('Post-event notes'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete event'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isPast ? Icons.history : Icons.event_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatEventDateTime(event.serveAt),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (isPast) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Past event',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (event.notes != null && event.notes!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(event.notes!, style: theme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.group_outlined, size: 18),
                      const SizedBox(width: 6),
                      const Text('People:'),
                      if (isPast)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            '${event.guestCount} (${event.appetite.label})',
                            style: theme.textTheme.titleSmall,
                          ),
                        )
                      else ...[
                        IconButton(
                          onPressed: event.guestCount > 1
                              ? () => notifier.updateEventGuestCount(
                                  event.id,
                                  event.guestCount - 1,
                                )
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '${event.guestCount}',
                          style: theme.textTheme.titleMedium,
                        ),
                        IconButton(
                          onPressed: () => notifier.updateEventGuestCount(
                            event.id,
                            event.guestCount + 1,
                          ),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ],
                  ),
                  if (!isPast) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final a in Appetite.values)
                          ChoiceChip(
                            label: Text(a.label),
                            selected: event.appetite == a,
                            onSelected: (_) =>
                                notifier.updateEventAppetite(event.id, a),
                          ),
                      ],
                    ),
                  ],
                  if (summary.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final entry in summary.entries)
                          Chip(
                            label: Text('${entry.value} ${entry.key.label}'),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (event.postEventNotes != null &&
              event.postEventNotes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.edit_note,
                      size: 20,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        event.postEventNotes!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Menu (${portions.length} dishes)',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              if (!isPast)
                TextButton.icon(
                  onPressed: () =>
                      _showPickDishDialog(context, state, event.id, notifier),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add dish'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (portions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No dishes on this menu yet.'),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < portions.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _EventDishRow(
                      eventId: event.id,
                      portion: portions[i],
                      dishName:
                          state.dishesById[portions[i].dishId]?.name ??
                          portions[i].dishId,
                      readOnly: isPast,
                      notifier: notifier,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              DishDetailScreen(dishId: portions[i].dishId),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    final newId = notifier.duplicateEvent(event.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Reused "${event.name}" as a new upcoming event.',
                        ),
                      ),
                    );
                    if (newId.isNotEmpty) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => EventDetailScreen(eventId: newId),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Reuse Event'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _showPostNotesDialog(context, event, notifier),
                  icon: const Icon(Icons.edit_note, size: 18),
                  label: Text(isPast ? 'Edit Notes' : 'Add Notes'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPickDishDialog(
    BuildContext context,
    AppState state,
    String eventId,
    AppStateNotifier notifier,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EventDishPickerSheet(eventId: eventId),
    );
  }

  void _showPostNotesDialog(
    BuildContext context,
    CookingEvent event,
    AppStateNotifier notifier,
  ) {
    final ctrl = TextEditingController(text: event.postEventNotes ?? '');
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Post-Event Notes'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'What worked? Anything to make more/less next time?',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              notifier.updateEventPostNotes(event.id, ctrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _EventDishPickerSheet extends ConsumerStatefulWidget {
  const _EventDishPickerSheet({required this.eventId});

  final String eventId;

  @override
  ConsumerState<_EventDishPickerSheet> createState() =>
      _EventDishPickerSheetState();
}

class _EventDishPickerSheetState extends ConsumerState<_EventDishPickerSheet> {
  String _query = '';
  bool _favoritesOnly = false;
  Course? _selectedCourse;
  final Set<String> _pickedIds = {};

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final event = state.events.where((e) => e.id == widget.eventId).firstOrNull;
    final alreadyOnMenu = event?.dishes.map((d) => d.dishId).toSet() ?? {};

    final matches = SearchIndex.search(
      state.dishes,
      DishFilter(
        query: _query,
        favoritesOnly: _favoritesOnly,
        courses: _selectedCourse == null ? const {} : {_selectedCourse!},
      ),
      cookLogs: state.cookLogs,
    );
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Text('Add Dishes', style: theme.textTheme.titleLarge),
                const Spacer(),
                Text(
                  '${matches.length} available',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              height: 44,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: 'Search dishes, ingredients, tags...',
                  prefixIcon: const Icon(Icons.search),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('Favorites'),
                  selected: _favoritesOnly,
                  onSelected: (v) => setState(() => _favoritesOnly = v),
                ),
                const SizedBox(width: 8),
                for (final course in Course.values) ...[
                  ChoiceChip(
                    label: Text(course.label),
                    selected: _selectedCourse == course,
                    onSelected: (selected) => setState(
                      () => _selectedCourse = selected ? course : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          Expanded(
            child: matches.isEmpty
                ? const Center(child: Text('No matching dishes found.'))
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final dish = matches[index];
                      final isPicked = _pickedIds.contains(dish.id);
                      final onMenu = alreadyOnMenu.contains(dish.id);
                      return Card(
                        margin: EdgeInsets.zero,
                        color: isPicked
                            ? theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.45)
                            : null,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          onTap: () {
                            setState(() {
                              if (isPicked) {
                                _pickedIds.remove(dish.id);
                              } else {
                                _pickedIds.add(dish.id);
                              }
                            });
                          },
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 56,
                              height: 56,
                              child: DishHeroMedia(dish: dish, compact: true),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dish.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (onMenu)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'On menu',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            [
                              dish.defaultCourse.label,
                              '${dish.servings} srv',
                              if (dish.totalMinutes != null)
                                '${dish.totalMinutes} min',
                              if (dish.tags.isNotEmpty)
                                dish.tags.take(2).map((t) => '#$t').join(' '),
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Checkbox(
                            value: isPicked,
                            onChanged: (v) {
                              setState(() {
                                if (v == true) {
                                  _pickedIds.add(dish.id);
                                } else {
                                  _pickedIds.remove(dish.id);
                                }
                              });
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _pickedIds.isEmpty
                      ? null
                      : () {
                          for (final dishId in _pickedIds) {
                            notifier.addDishToEvent(widget.eventId, dishId);
                          }
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _pickedIds.length == 1
                                    ? 'Added 1 dish to menu.'
                                    : 'Added ${_pickedIds.length} dishes to menu.',
                              ),
                            ),
                          );
                        },
                  child: Text(
                    _pickedIds.isEmpty
                        ? 'Select dishes to add'
                        : (_pickedIds.length == 1
                              ? 'Add 1 dish'
                              : 'Add ${_pickedIds.length} dishes'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventDishRow extends StatelessWidget {
  const _EventDishRow({
    required this.eventId,
    required this.portion,
    required this.dishName,
    required this.readOnly,
    required this.notifier,
    required this.onTap,
  });

  final String eventId;
  final DishPortion portion;
  final String dishName;
  final bool readOnly;
  final AppStateNotifier notifier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final srvText = portion.effectiveServings.toStringAsFixed(1);
    final scaleText = '×${portion.scaleFactor.toStringAsFixed(2)}';

    return ListTile(
      onTap: onTap,
      title: Text(dishName),
      subtitle: Text(
        '${portion.course.label} · $srvText srv ($scaleText)'
        '${portion.isLocked ? ' · Locked' : ''}',
      ),
      trailing: readOnly
          ? const Icon(Icons.chevron_right, size: 18)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  onPressed: () => notifier.setEventDishOverride(
                    eventId,
                    portion.eventDishId,
                    (portion.effectiveServings - 0.5).clamp(0.5, 100),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => notifier.setEventDishOverride(
                    eventId,
                    portion.eventDishId,
                    portion.effectiveServings + 0.5,
                  ),
                ),
                if (portion.isLocked)
                  IconButton(
                    tooltip: 'Reset to suggested',
                    icon: Icon(
                      Icons.lock_reset,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    onPressed: () => notifier.setEventDishOverride(
                      eventId,
                      portion.eventDishId,
                      null,
                    ),
                  ),
                IconButton(
                  tooltip: 'Remove dish',
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => notifier.removeDishFromEvent(
                    eventId,
                    portion.eventDishId,
                  ),
                ),
              ],
            ),
    );
  }
}
