import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/search_index.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'dish_detail_screen.dart';
import 'liquid_glass.dart';

enum RecipeViewMode {
  twoColumnGrid,
  list;

  RecipeViewMode get next =>
      this == RecipeViewMode.twoColumnGrid
          ? RecipeViewMode.list
          : RecipeViewMode.twoColumnGrid;
}

/// Shared UI controls for the Recipes tab so the AppBar overflow menu
/// can toggle view mode and multi-select without crowding the body.
class RecipesUiState {
  const RecipesUiState({
    this.viewMode = RecipeViewMode.twoColumnGrid,
    this.selectionMode = false,
    this.selectedIds = const {},
  });

  final RecipeViewMode viewMode;
  final bool selectionMode;
  final Set<String> selectedIds;

  RecipesUiState copyWith({
    RecipeViewMode? viewMode,
    bool? selectionMode,
    Set<String>? selectedIds,
  }) => RecipesUiState(
    viewMode: viewMode ?? this.viewMode,
    selectionMode: selectionMode ?? this.selectionMode,
    selectedIds: selectedIds ?? this.selectedIds,
  );
}

final recipesUiProvider =
    NotifierProvider<RecipesUiNotifier, RecipesUiState>(RecipesUiNotifier.new);

class RecipesUiNotifier extends Notifier<RecipesUiState> {
  @override
  RecipesUiState build() => const RecipesUiState();

  void toggleViewMode() {
    state = state.copyWith(viewMode: state.viewMode.next);
  }

  void setSelectionMode(bool active) {
    state = state.copyWith(
      selectionMode: active,
      selectedIds: active ? state.selectedIds : const {},
    );
  }

  void toggleSelected(String dishId) {
    final next = Set<String>.from(state.selectedIds);
    if (next.contains(dishId)) {
      next.remove(dishId);
      state = state.copyWith(
        selectedIds: next,
        selectionMode: next.isNotEmpty,
      );
    } else {
      next.add(dishId);
      state = state.copyWith(selectedIds: next, selectionMode: true);
    }
  }

  void selectAll(Iterable<String> ids) {
    state = state.copyWith(selectedIds: ids.toSet(), selectionMode: true);
  }

  void clearSelection() {
    state = state.copyWith(selectedIds: const {}, selectionMode: false);
  }
}

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final ui = ref.watch(recipesUiProvider);
    final uiNotifier = ref.read(recipesUiProvider.notifier);
    final dishes = state.filteredDishes;
    final filter = state.filter;
    final theme = Theme.of(context);

    return Column(
      children: [
        // Clean single-row search bar + Filters button
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    onChanged: (q) => notifier.updateFilter(query: q),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: 'Search dishes or ingredients...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 44,
                      ),
                      contentPadding: const EdgeInsets.only(right: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(
                          color: theme.brightness == Brightness.dark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: Badge(
                  isLabelVisible: filter.activeCount > 0,
                  label: Text('${filter.activeCount}'),
                  child: filter.hasActiveFiltersOrSort
                      ? IconButton.filled(
                          tooltip: 'Filters & Sort',
                          padding: EdgeInsets.zero,
                          onPressed: () => _showAllFiltersSheet(context),
                          icon: const Icon(Icons.tune, size: 20),
                        )
                      : GlassSurface(
                          borderRadius: BorderRadius.circular(22),
                          child: IconButton(
                            tooltip: 'Filters & Sort',
                            padding: EdgeInsets.zero,
                            onPressed: () => _showAllFiltersSheet(context),
                            icon: Icon(
                              Icons.tune,
                              size: 20,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),

        // Show compact active-filter pills only when filters are applied
        if (filter.activeCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Clear'),
                    onPressed: notifier.clearFilters,
                  ),
                  if (filter.favoritesOnly) ...[
                    const SizedBox(width: 6),
                    InputChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Favorites'),
                      onDeleted: () =>
                          notifier.updateFilter(favoritesOnly: false),
                    ),
                  ],
                  if (filter.maxTotalMinutes != null) ...[
                    const SizedBox(width: 6),
                    InputChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('≤ ${filter.maxTotalMinutes} min'),
                      onDeleted: () =>
                          notifier.updateFilter(clearMaxTime: true),
                    ),
                  ],
                  for (final course in filter.courses) ...[
                    const SizedBox(width: 6),
                    InputChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(course.label),
                      onDeleted: () {
                        final next = Set<Course>.from(filter.courses)
                          ..remove(course);
                        notifier.updateFilter(courses: next);
                      },
                    ),
                  ],
                  for (final tag in filter.tags) ...[
                    const SizedBox(width: 6),
                    InputChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('#$tag'),
                      onDeleted: () {
                        final next = Set<String>.from(filter.tags)
                          ..remove(tag);
                        notifier.updateFilter(tags: next);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

        // Selection bar (only visible in multi-select mode)
        if (ui.selectionMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(
              children: [
                Text(
                  '${ui.selectedIds.length} selected',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () {
                    if (ui.selectedIds.length == dishes.length) {
                      uiNotifier.selectAll(const []);
                    } else {
                      uiNotifier.selectAll(dishes.map((d) => d.id));
                    }
                  },
                  child: Text(
                    ui.selectedIds.length == dishes.length && dishes.isNotEmpty
                        ? 'Clear'
                        : 'Select all',
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: uiNotifier.clearSelection,
                  child: const Text('Done'),
                ),
              ],
            ),
          ),

        // Dishes grid / list
        Expanded(
          child: dishes.isEmpty
              ? const Center(
                  child: Text('No matching dishes. Tap + to record one!'),
                )
              : switch (ui.viewMode) {
                  RecipeViewMode.twoColumnGrid => GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 110),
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
                      return _DishGridCard(
                        dish: dish,
                        selectionMode: ui.selectionMode,
                        isSelected: ui.selectedIds.contains(dish.id),
                        onTap: () => ui.selectionMode
                            ? uiNotifier.toggleSelected(dish.id)
                            : _openDetail(context, dish.id),
                        onLongPress: () => uiNotifier.toggleSelected(dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                  RecipeViewMode.list => ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 110),
                    itemCount: dishes.length,
                    itemBuilder: (context, index) {
                      final dish = dishes[index];
                      return _CompactDishTile(
                        dish: dish,
                        selectionMode: ui.selectionMode,
                        isSelected: ui.selectedIds.contains(dish.id),
                        onTap: () => ui.selectionMode
                            ? uiNotifier.toggleSelected(dish.id)
                            : _openDetail(context, dish.id),
                        onLongPress: () => uiNotifier.toggleSelected(dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                },
        ),

        // Floating glass batch action bar (multi-select)
        if (ui.selectionMode && ui.selectedIds.isNotEmpty)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: GlassSurface(
                borderRadius: BorderRadius.circular(30),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _GlassActionItem(
                        icon: Icons.calendar_today,
                        label: 'Schedule',
                        highlighted: true,
                        onTap: () => _showBatchScheduleSheet(
                          context,
                          ui.selectedIds.toList(),
                          uiNotifier.clearSelection,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _GlassActionItem(
                        icon: Icons.celebration_outlined,
                        label: 'Event',
                        onTap: () => _showBatchEventSheet(
                          context,
                          state,
                          notifier,
                          ui.selectedIds.toList(),
                          uiNotifier.clearSelection,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _GlassActionItem(
                        icon: Icons.playlist_add,
                        label: 'To Cook',
                        onTap: () {
                          final ids = ui.selectedIds.toList();
                          for (final id in ids) {
                            notifier.addToPlan(id);
                          }
                          uiNotifier.clearSelection();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ids.length == 1
                                    ? 'Added 1 dish to To Cook.'
                                    : 'Added ${ids.length} dishes to To Cook.',
                              ),
                            ),
                          );
                        },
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
    List<String> ids,
    VoidCallback onDone,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _BatchScheduleSheet(dishIds: ids, onDone: onDone),
    );
  }

  void _showBatchEventSheet(
    BuildContext context,
    AppState state,
    AppStateNotifier notifier,
    List<String> ids,
    VoidCallback onDone,
  ) {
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
                    onDone();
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
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
            child: Row(
              children: [
                Text('Filters & Sort', style: theme.textTheme.titleLarge),
                const Spacer(),
                TextButton(
                  onPressed: filter.hasActiveFiltersOrSort
                      ? () {
                          notifier.clearFilters();
                          notifier.updateFilter(sort: DishSort.recentlyAdded);
                        }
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
                Text('Sort by', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in const [
                      (DishSort.recentlyAdded, 'Recently Added'),
                      (DishSort.recentlyCooked, 'Recently Cooked'),
                      (DishSort.mostCooked, 'Most Cooked'),
                      (DishSort.alphabetical, 'A–Z'),
                      (DishSort.rating, 'Highest Rated'),
                    ])
                      ChoiceChip(
                        label: Text(option.$2),
                        selected: filter.sort == option.$1,
                        onSelected: (_) =>
                            notifier.updateFilter(sort: option.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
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
                const SizedBox(height: 18),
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
                const SizedBox(height: 18),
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
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
          ),
        ],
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isSelected
            ? BorderSide(color: theme.colorScheme.primary, width: 2.5)
            : BorderSide(
                color: theme.brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.white.withValues(alpha: 0.85),
              ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 136,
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

class _GlassActionItem extends StatelessWidget {
  const _GlassActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = highlighted
        ? theme.colorScheme.primary
        : theme.colorScheme.primary.withValues(alpha: isDark ? 0.16 : 0.10);
    final fg = highlighted
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.primary;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayPill extends StatelessWidget {
  const _OverlayPill({
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white,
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
