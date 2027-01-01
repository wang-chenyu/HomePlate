import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/search_index.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'dish_detail_screen.dart';

class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key, this.onSelectionModeChanged});

  final ValueChanged<bool>? onSelectionModeChanged;

  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

enum _RecipeViewMode {
  twoColumnGrid(
    nextTooltip: 'Switch to list view',
    nextIcon: Icons.view_list_outlined,
  ),
  list(
    nextTooltip: 'Switch to grid view',
    nextIcon: Icons.grid_view_outlined,
  );

  const _RecipeViewMode({
    required this.nextTooltip,
    required this.nextIcon,
  });

  final String nextTooltip;
  final IconData nextIcon;

  _RecipeViewMode get next =>
      _RecipeViewMode.values[(index + 1) % _RecipeViewMode.values.length];
}

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  _RecipeViewMode _viewMode = _RecipeViewMode.twoColumnGrid;
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  void _setSelectionMode(bool active) {
    if (_selectionMode != active) {
      _selectionMode = active;
      widget.onSelectionModeChanged?.call(active);
    }
  }

  void _toggleSelection(String dishId) {
    setState(() {
      if (_selectedIds.contains(dishId)) {
        _selectedIds.remove(dishId);
        if (_selectedIds.isEmpty) _setSelectionMode(false);
      } else {
        _setSelectionMode(true);
        _selectedIds.add(dishId);
      }
    });
  }

  void _exitSelection() {
    setState(() {
      _setSelectionMode(false);
      _selectedIds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final dishes = state.filteredDishes;
    final filter = state.filter;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    onChanged: (q) => notifier.updateFilter(query: q),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: 'Search dishes, ingredients (e.g., 豆腐)',
                      prefixIcon: const Icon(Icons.search),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      suffixIcon: PopupMenuButton<DishSort>(
                        icon: const Icon(Icons.sort),
                        tooltip: 'Sort',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        initialValue: filter.sort,
                        onSelected: (sort) => notifier.updateFilter(sort: sort),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: DishSort.recentlyAdded,
                            child: Text('Recently Added'),
                          ),
                          PopupMenuItem(
                            value: DishSort.recentlyCooked,
                            child: Text('Recently Cooked'),
                          ),
                          PopupMenuItem(
                            value: DishSort.mostCooked,
                            child: Text('Most Cooked'),
                          ),
                          PopupMenuItem(
                            value: DishSort.alphabetical,
                            child: Text('A–Z'),
                          ),
                          PopupMenuItem(
                            value: DishSort.rating,
                            child: Text('Highest Rated'),
                          ),
                        ],
                      ),
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton.filledTonal(
                  tooltip: _selectionMode
                      ? 'Exit multi-select'
                      : 'Select multiple dishes',
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    if (_selectionMode) {
                      _exitSelection();
                    } else {
                      setState(() => _setSelectionMode(true));
                    }
                  },
                  icon: Icon(
                    _selectionMode ? Icons.close : Icons.checklist_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton.filledTonal(
                  tooltip: _viewMode.nextTooltip,
                  padding: EdgeInsets.zero,
                  onPressed: () =>
                      setState(() => _viewMode = _viewMode.next),
                  icon: Icon(_viewMode.nextIcon),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              ActionChip(
                avatar: const Icon(Icons.tune, size: 16),
                label: Text(
                  filter.activeCount > 0
                      ? 'Filters (${filter.activeCount})'
                      : 'Filters',
                ),
                onPressed: () => _showAllFiltersSheet(context),
              ),
              if (filter.activeCount > 0) ...[
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.close, size: 16),
                  label: const Text('Clear'),
                  onPressed: notifier.clearFilters,
                ),
              ],
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Favorites'),
                selected: filter.favoritesOnly,
                onSelected: (v) => notifier.updateFilter(favoritesOnly: v),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('≤ 30 min'),
                selected: filter.maxTotalMinutes == 30,
                onSelected: (v) => notifier.updateFilter(
                  maxTotalMinutes: v ? 30 : null,
                  clearMaxTime: !v,
                ),
              ),
              for (final course in filter.courses) ...[
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(course.label),
                  selected: true,
                  onSelected: (_) {
                    final next = Set<Course>.from(filter.courses)
                      ..remove(course);
                    notifier.updateFilter(courses: next);
                  },
                ),
              ],
              for (final tag in state.allTags.toList()..sort()) ...[
                const SizedBox(width: 8),
                FilterChip(
                  label: Text('#$tag'),
                  selected: filter.tags.contains(tag),
                  onSelected: (selected) {
                    final next = Set<String>.from(filter.tags);
                    if (selected) {
                      next.add(tag);
                    } else {
                      next.remove(tag);
                    }
                    notifier.updateFilter(tags: next);
                  },
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Text(
                _selectionMode
                    ? '${_selectedIds.length} selected'
                    : (filter.activeCount > 0 || filter.query.trim().isNotEmpty
                          ? '${dishes.length} of ${state.dishes.length} dishes'
                          : '${state.dishes.length} ${state.dishes.length == 1 ? 'dish' : 'dishes'}'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _selectionMode
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: _selectionMode ? FontWeight.w600 : null,
                ),
              ),
              const Spacer(),
              if (_selectionMode) ...[
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () {
                    setState(() {
                      if (_selectedIds.length == dishes.length) {
                        _selectedIds.clear();
                      } else {
                        _selectedIds
                          ..clear()
                          ..addAll(dishes.map((d) => d.id));
                      }
                    });
                  },
                  child: Text(
                    _selectedIds.length == dishes.length && dishes.isNotEmpty
                        ? 'Clear'
                        : 'Select all',
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: dishes.isEmpty
              ? const Center(
                  child: Text('No matching dishes. Tap + to record one!'),
                )
              : switch (_viewMode) {
                  _RecipeViewMode.twoColumnGrid => GridView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      _selectionMode ? 104 : 96,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 232,
                        ),
                    itemCount: dishes.length,
                    itemBuilder: (context, index) {
                      final dish = dishes[index];
                      final isSelected = _selectedIds.contains(dish.id);
                      return _DishGridCard(
                        dish: dish,
                        selectionMode: _selectionMode,
                        isSelected: isSelected,
                        onTap: () => _selectionMode
                            ? _toggleSelection(dish.id)
                            : _openDetail(context, dish.id),
                        onLongPress: () => _toggleSelection(dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                  _RecipeViewMode.list => ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      _selectionMode ? 104 : 96,
                    ),
                    itemCount: dishes.length,
                    itemBuilder: (context, index) {
                      final dish = dishes[index];
                      final isSelected = _selectedIds.contains(dish.id);
                      return _CompactDishTile(
                        dish: dish,
                        selectionMode: _selectionMode,
                        isSelected: isSelected,
                        onTap: () => _selectionMode
                            ? _toggleSelection(dish.id)
                            : _openDetail(context, dish.id),
                        onLongPress: () => _toggleSelection(dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                },
        ),
        if (_selectionMode && _selectedIds.isNotEmpty)
          Material(
            elevation: 6,
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            _showBatchScheduleSheet(context, notifier),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: const Text('Schedule'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            _showBatchEventSheet(context, state, notifier),
                        icon: const Icon(Icons.celebration_outlined, size: 16),
                        label: const Text('Event'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final count = _selectedIds.length;
                          for (final id in _selectedIds) {
                            notifier.addToPlan(id);
                          }
                          _exitSelection();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                count == 1
                                    ? 'Added 1 dish to To Cook.'
                                    : 'Added $count dishes to To Cook.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.playlist_add, size: 16),
                        label: const Text('To Cook'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _openDetail(BuildContext context, String dishId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DishDetailScreen(dishId: dishId),
      ),
    );
  }

  void _showAllFiltersSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AllFiltersSheet(),
    );
  }

  void _showBatchScheduleSheet(
    BuildContext context,
    AppStateNotifier notifier,
  ) {
    final ids = List<String>.from(_selectedIds);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _BatchScheduleSheet(
        dishIds: ids,
        onDone: _exitSelection,
      ),
    );
  }

  void _showBatchEventSheet(
    BuildContext context,
    AppState state,
    AppStateNotifier notifier,
  ) {
    final ids = List<String>.from(_selectedIds);
    final now = DateTime.now();
    final upcoming = state.events
        .where((e) => !e.serveAt.isBefore(now))
        .toList()
      ..sort((a, b) => a.serveAt.compareTo(b.serveAt));

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                ids.length == 1
                    ? 'Add 1 dish to Event'
                    : 'Add ${ids.length} dishes to Event',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (upcoming.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No upcoming events yet. Create one in Plan → Events.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final ev in upcoming)
                ListTile(
                  leading: const Icon(Icons.celebration_outlined),
                  title: Text(ev.name),
                  subtitle: Text(
                    '${ev.guestCount} people · ${ev.dishes.length} dishes',
                  ),
                  trailing: const Icon(Icons.add_circle_outline),
                  onTap: () {
                    for (final id in ids) {
                      notifier.addDishToEvent(ev.id, id);
                    }
                    Navigator.of(sheetContext).pop();
                    _exitSelection();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ids.length == 1
                              ? 'Added 1 dish to "${ev.name}".'
                              : 'Added ${ids.length} dishes to "${ev.name}".',
                        ),
                      ),
                    );
                  },
                ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _BatchScheduleSheet extends ConsumerStatefulWidget {
  const _BatchScheduleSheet({
    required this.dishIds,
    required this.onDone,
  });

  final List<String> dishIds;
  final VoidCallback onDone;

  @override
  ConsumerState<_BatchScheduleSheet> createState() =>
      _BatchScheduleSheetState();
}

class _BatchScheduleSheetState extends ConsumerState<_BatchScheduleSheet> {
  DateTime _selectedDate = DateTime.now();
  String _selectedSlot = 'Dinner';

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final today = _dayOnly(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final isToday = _dayOnly(_selectedDate) == today;
    final isTomorrow = _dayOnly(_selectedDate) == tomorrow;
    final slots = ref.watch(appStateProvider).settings.mealSlots;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.dishIds.length == 1
                ? 'Schedule 1 dish'
                : 'Schedule ${widget.dishIds.length} dishes',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Today'),
                selected: isToday,
                onSelected: (_) => setState(() => _selectedDate = today),
              ),
              ChoiceChip(
                label: const Text('Tomorrow'),
                selected: isTomorrow,
                onSelected: (_) => setState(() => _selectedDate = tomorrow),
              ),
              ActionChip(
                avatar: const Icon(Icons.calendar_today, size: 16),
                label: Text(
                  (!isToday && !isTomorrow)
                      ? '${_selectedDate.month}/${_selectedDate.day}'
                      : 'Pick date',
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: today,
                    lastDate: today.add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final slot in slots)
                ChoiceChip(
                  label: Text(slot),
                  selected: _selectedSlot == slot,
                  onSelected: (_) => setState(() => _selectedSlot = slot),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              final notifier = ref.read(appStateProvider.notifier);
              for (final id in widget.dishIds) {
                notifier.addToPlan(
                  id,
                  date: _dayOnly(_selectedDate),
                  mealSlot: _selectedSlot,
                );
              }
              Navigator.of(context).pop();
              widget.onDone();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    widget.dishIds.length == 1
                        ? 'Scheduled 1 dish for $_selectedSlot.'
                        : 'Scheduled ${widget.dishIds.length} dishes for $_selectedSlot.',
                  ),
                ),
              );
            },
            child: const Text('Add to Scheduled Meals'),
          ),
        ],
      ),
    );
  }
}

class _AllFiltersSheet extends ConsumerWidget {
  const _AllFiltersSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final filter = state.filter;
    final allTags = state.allTags.toList()..sort();
    final matchCount = state.filteredDishes.length;
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
            child: Row(
              children: [
                Text(
                  'Filter Recipes',
                  style: theme.textTheme.titleLarge,
                ),
                const Spacer(),
                TextButton(
                  onPressed: filter.activeCount > 0
                      ? notifier.clearFilters
                      : null,
                  child: const Text('Clear all'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                Text('Quick', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Favorites'),
                      selected: filter.favoritesOnly,
                      onSelected: (v) =>
                          notifier.updateFilter(favoritesOnly: v),
                    ),
                    FilterChip(
                      label: const Text('≤ 30 min'),
                      selected: filter.maxTotalMinutes == 30,
                      onSelected: (v) => notifier.updateFilter(
                        maxTotalMinutes: v ? 30 : null,
                        clearMaxTime: !v,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Course', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final course in Course.values)
                      FilterChip(
                        label: Text(course.label),
                        selected: filter.courses.contains(course),
                        onSelected: (selected) {
                          final next = Set<Course>.from(filter.courses);
                          if (selected) {
                            next.add(course);
                          } else {
                            next.remove(course);
                          }
                          notifier.updateFilter(courses: next);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Tags (${allTags.length})',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                if (allTags.isEmpty)
                  Text(
                    'No tags yet. Add tags in Settings → Manage tags.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in allTags)
                        FilterChip(
                          label: Text('#$tag'),
                          selected: filter.tags.contains(tag),
                          onSelected: (selected) {
                            final next = Set<String>.from(filter.tags);
                            if (selected) {
                              next.add(tag);
                            } else {
                              next.remove(tag);
                            }
                            notifier.updateFilter(tags: next);
                          },
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  matchCount == 1
                      ? 'Show 1 dish'
                      : 'Show $matchCount dishes',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DishGridCard extends StatelessWidget {
  const _DishGridCard({
    required this.dish,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleFavorite,
    this.selectionMode = false,
    this.isSelected = false,
  });

  final Dish dish;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleFavorite;
  final bool selectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: isSelected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide(color: theme.colorScheme.primary, width: 2.5)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 132,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DishHeroMedia(dish: dish, compact: true),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x18000000),
                          Color(0x00000000),
                          Color(0x55000000),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: selectionMode
                        ? CircleAvatar(
                            radius: 14,
                            backgroundColor: isSelected
                                ? theme.colorScheme.primary
                                : Colors.black.withValues(alpha: 0.45),
                            child: Icon(
                              isSelected ? Icons.check : Icons.circle_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                          )
                        : Material(
                            color: Colors.black.withValues(alpha: 0.35),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onToggleFavorite,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  dish.isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 18,
                                  color: dish.isFavorite
                                      ? const Color(0xFFFF6B6B)
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (dish.totalMinutes != null)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: _OverlayPill(
                        icon: Icons.schedule,
                        label: '${dish.totalMinutes}m',
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dish.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      [
                        dish.defaultCourse.label,
                        '${dish.servings} srv',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactDishTile extends StatelessWidget {
  const _CompactDishTile({
    required this.dish,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleFavorite,
    this.selectionMode = false,
    this.isSelected = false,
  });

  final Dish dish;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleFavorite;
  final bool selectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      color: isSelected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.45)
          : null,
      child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 64,
            height: 64,
            child: DishHeroMedia(dish: dish, compact: true),
          ),
        ),
        title: Text(
          dish.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          [
            dish.defaultCourse.label,
            '${dish.servings} srv',
            if (dish.totalMinutes != null) '${dish.totalMinutes} min',
          ].join(' · '),
        ),
        trailing: selectionMode
            ? Checkbox(
                value: isSelected,
                onChanged: (_) => onTap(),
              )
            : IconButton(
                icon: Icon(
                  dish.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: dish.isFavorite ? theme.colorScheme.error : null,
                ),
                onPressed: onToggleFavorite,
              ),
      ),
    );
  }
}

class _OverlayPill extends StatelessWidget {
  const _OverlayPill({
    required this.label,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final fg = foregroundColor ?? Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders a dish's cover photo when available, or a warm styled placeholder
/// tailored to the dish's course when no photo has been recorded yet.
class DishHeroMedia extends StatelessWidget {
  const DishHeroMedia({
    super.key,
    required this.dish,
    this.compact = false,
  });

  final Dish dish;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (dish.photoUrls.isNotEmpty) {
      final source = dish.photoUrls.first;
      if (source.startsWith('http://') || source.startsWith('https://')) {
        return Image.network(
          source,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
        );
      }
      return Image.file(
        File(source),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    final palette = _paletteForCourse(dish.defaultCourse, dish.name.hashCode);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.colors,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              palette.icon,
              size: compact ? 28 : 56,
              color: Colors.white.withValues(alpha: 0.92),
            ),
            if (!compact) ...[
              const SizedBox(height: 8),
              Text(
                'Add a photo',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  _CoursePalette _paletteForCourse(Course course, int seed) {
    switch (course) {
      case Course.main:
        return seed.isEven
            ? const _CoursePalette(
                colors: [Color(0xFFC85A32), Color(0xFF7D2E18)],
                icon: Icons.dinner_dining,
              )
            : const _CoursePalette(
                colors: [Color(0xFFD97736), Color(0xFF8C3B1F)],
                icon: Icons.local_dining,
              );
      case Course.side:
        return const _CoursePalette(
          colors: [Color(0xFF4F8A5B), Color(0xFF285233)],
          icon: Icons.eco_outlined,
        );
      case Course.soup:
        return const _CoursePalette(
          colors: [Color(0xFFD98E32), Color(0xFF9C541A)],
          icon: Icons.soup_kitchen_outlined,
        );
      case Course.staple:
        return const _CoursePalette(
          colors: [Color(0xFFA68A64), Color(0xFF6B533B)],
          icon: Icons.rice_bowl_outlined,
        );
      case Course.appetizer:
        return const _CoursePalette(
          colors: [Color(0xFF8C6239), Color(0xFF4F341D)],
          icon: Icons.tapas_outlined,
        );
      case Course.dessert:
        return const _CoursePalette(
          colors: [Color(0xFFC26A7E), Color(0xFF7A3447)],
          icon: Icons.cake_outlined,
        );
      case Course.drink:
        return const _CoursePalette(
          colors: [Color(0xFF4E8098), Color(0xFF274A5E)],
          icon: Icons.local_cafe_outlined,
        );
    }
  }
}

class _CoursePalette {
  const _CoursePalette({required this.colors, required this.icon});
  final List<Color> colors;
  final IconData icon;
}
