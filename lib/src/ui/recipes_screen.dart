import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/search_index.dart';
import '../state/app_state.dart';
import 'dish_detail_screen.dart';

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final dishes = state.filteredDishes;
    final filter = state.filter;
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            onChanged: (q) => notifier.updateFilter(query: q),
            decoration: InputDecoration(
              hintText: 'Search dishes, ingredients, tags (e.g., 豆腐)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: PopupMenuButton<DishSort>(
                icon: const Icon(Icons.sort),
                tooltip: 'Sort',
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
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
        const SizedBox(height: 4),
        Expanded(
          child: dishes.isEmpty
              ? const Center(
                  child: Text('No matching dishes. Tap + to record one!'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: dishes.length,
                  itemBuilder: (context, index) {
                    final dish = dishes[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DishDetailScreen(dishId: dish.id),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.restaurant,
                            color: theme.colorScheme.onPrimaryContainer,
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
                            if (dish.isIncomplete)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Draft',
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
                            if (dish.ingredients.isNotEmpty)
                              '${dish.ingredients.length} ingredients',
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            dish.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: dish.isFavorite
                                ? theme.colorScheme.error
                                : null,
                          ),
                          onPressed: () => notifier.toggleFavorite(dish.id),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
