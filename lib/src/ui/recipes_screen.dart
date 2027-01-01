import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/search_index.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'dish_detail_screen.dart';

class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key});

  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

enum _RecipeViewMode {
  largeCards(
    nextTooltip: 'Switch to 2-column grid',
    nextIcon: Icons.grid_view_outlined,
  ),
  twoColumnGrid(
    nextTooltip: 'Switch to list view',
    nextIcon: Icons.view_list_outlined,
  ),
  list(
    nextTooltip: 'Switch to large cards',
    nextIcon: Icons.view_agenda_outlined,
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
  _RecipeViewMode _viewMode = _RecipeViewMode.largeCards;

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
        const SizedBox(height: 8),
        Expanded(
          child: dishes.isEmpty
              ? const Center(
                  child: Text('No matching dishes. Tap + to record one!'),
                )
              : switch (_viewMode) {
                  _RecipeViewMode.largeCards => ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: dishes.length,
                    itemBuilder: (context, index) {
                      final dish = dishes[index];
                      return _DishPhotoCard(
                        dish: dish,
                        onTap: () => _openDetail(context, dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                  _RecipeViewMode.twoColumnGrid => GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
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
                        onTap: () => _openDetail(context, dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                  _RecipeViewMode.list => ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: dishes.length,
                    itemBuilder: (context, index) {
                      final dish = dishes[index];
                      return _CompactDishTile(
                        dish: dish,
                        onTap: () => _openDetail(context, dish.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(dish.id),
                      );
                    },
                  ),
                },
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

class _DishPhotoCard extends StatelessWidget {
  const _DishPhotoCard({
    required this.dish,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Dish dish;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Large dish photo / visual hero
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DishHeroMedia(dish: dish),
                  // Subtle bottom scrim for badge legibility
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x22000000),
                          Color(0x00000000),
                          Color(0x66000000),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                  // Top-left course / draft badge
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Row(
                      children: [
                        _OverlayPill(label: dish.defaultCourse.label),
                        if (dish.isIncomplete) ...[
                          const SizedBox(width: 6),
                          _OverlayPill(
                            label: 'Draft',
                            backgroundColor: theme.colorScheme.tertiaryContainer
                                .withValues(alpha: 0.92),
                            foregroundColor:
                                theme.colorScheme.onTertiaryContainer,
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Top-right favorite button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: dish.isFavorite
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        icon: Icon(
                          dish.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: dish.isFavorite
                              ? const Color(0xFFFF6B6B)
                              : Colors.white,
                        ),
                        onPressed: onToggleFavorite,
                      ),
                    ),
                  ),
                  // Bottom-left quick time badge
                  if (dish.totalMinutes != null)
                    Positioned(
                      bottom: 12,
                      left: 12,
                      child: _OverlayPill(
                        icon: Icons.schedule,
                        label: '${dish.totalMinutes} min',
                      ),
                    ),
                ],
              ),
            ),
            // Card footer
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      '${dish.servings} servings',
                      if (dish.ingredients.isNotEmpty)
                        '${dish.ingredients.length} ingredients'
                      else
                        'No ingredients yet',
                    ].join(' · '),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (dish.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final tag in dish.tags.take(3))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '#$tag',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DishGridCard extends StatelessWidget {
  const _DishGridCard({
    required this.dish,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Dish dish;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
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
                    child: Material(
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
    required this.onToggleFavorite,
  });

  final Dish dish;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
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
        trailing: IconButton(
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
      final url = dish.photoUrls.first;
      return Image.network(
        url,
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
