import '../models/enums.dart';
import '../models/models.dart';

/// Sort options for the recipe book.
enum DishSort {
  recentlyAdded,
  recentlyCooked,
  mostCooked,
  alphabetical,
  rating,
}

/// Filter criteria for browsing the recipe book.
class DishFilter {
  const DishFilter({
    this.query = '',
    this.categoryIds = const {},
    this.courses = const {},
    this.tags = const {},
    this.favoritesOnly = false,
    this.maxTotalMinutes,
    this.ingredientIds = const {},
    this.sort = DishSort.recentlyAdded,
  });

  final String query;
  final Set<String> categoryIds;
  final Set<Course> courses;
  final Set<String> tags;
  final bool favoritesOnly;
  final int? maxTotalMinutes;
  final Set<String> ingredientIds;
  final DishSort sort;

  bool get hasNonDefaultSort => sort != DishSort.recentlyAdded;

  bool get hasActiveFiltersOrSort => activeCount > 0 || hasNonDefaultSort;

  int get activeCount =>
      (favoritesOnly ? 1 : 0) +
      (maxTotalMinutes != null ? 1 : 0) +
      categoryIds.length +
      courses.length +
      tags.length +
      ingredientIds.length;
}

/// Local Unicode- and CJK-friendly search & filter engine.
/// Matches substrings anywhere in text (so "豆腐" finds "麻婆豆腐")
/// without relying on spaces between words.
class SearchIndex {
  const SearchIndex._();

  static String _normalize(String s) => s.trim().toLowerCase();

  static List<Dish> search(
    List<Dish> dishes,
    DishFilter filter, {
    List<CookLog> cookLogs = const [],
  }) {
    final q = _normalize(filter.query);

    final results = dishes.where((dish) {
      if (filter.favoritesOnly && !dish.isFavorite) return false;

      if (filter.maxTotalMinutes != null) {
        final total = dish.totalMinutes;
        if (total == null || total > filter.maxTotalMinutes!) return false;
      }

      if (filter.categoryIds.isNotEmpty &&
          !filter.categoryIds.any(dish.categoryIds.contains)) {
        return false;
      }

      if (filter.courses.isNotEmpty &&
          !filter.courses.contains(dish.defaultCourse)) {
        return false;
      }

      if (filter.tags.isNotEmpty && !filter.tags.every(dish.tags.contains)) {
        return false;
      }

      if (filter.ingredientIds.isNotEmpty) {
        final dishIngIds = dish.ingredients.map((i) => i.ingredientId).toSet();
        if (!filter.ingredientIds.every(dishIngIds.contains)) return false;
      }

      if (q.isNotEmpty) {
        final matchesName = _normalize(dish.name).contains(q);
        final matchesNotes =
            dish.notes != null && _normalize(dish.notes!).contains(q);
        final matchesTag = dish.tags.any((t) => _normalize(t).contains(q));
        final matchesIngredient = dish.ingredients.any(
          (i) => _normalize(i.name).contains(q),
        );
        if (!matchesName &&
            !matchesNotes &&
            !matchesTag &&
            !matchesIngredient) {
          return false;
        }
      }

      return true;
    }).toList();

    final lastCooked = <String, DateTime>{};
    final cookCount = <String, int>{};
    final ratingSums = <String, int>{};
    final ratingCounts = <String, int>{};

    for (final log in cookLogs) {
      cookCount[log.dishId] = (cookCount[log.dishId] ?? 0) + 1;
      final prev = lastCooked[log.dishId];
      if (prev == null || log.cookedAt.isAfter(prev)) {
        lastCooked[log.dishId] = log.cookedAt;
      }
      if (log.rating != null) {
        ratingSums[log.dishId] = (ratingSums[log.dishId] ?? 0) + log.rating!;
        ratingCounts[log.dishId] = (ratingCounts[log.dishId] ?? 0) + 1;
      }
    }

    results.sort((a, b) {
      switch (filter.sort) {
        case DishSort.recentlyAdded:
          return b.createdAt.compareTo(a.createdAt);
        case DishSort.recentlyCooked:
          final da = lastCooked[a.id] ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = lastCooked[b.id] ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        case DishSort.mostCooked:
          return (cookCount[b.id] ?? 0).compareTo(cookCount[a.id] ?? 0);
        case DishSort.alphabetical:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case DishSort.rating:
          final ra = (ratingCounts[a.id] ?? 0) > 0
              ? ratingSums[a.id]! / ratingCounts[a.id]!
              : 0.0;
          final rb = (ratingCounts[b.id] ?? 0) > 0
              ? ratingSums[b.id]! / ratingCounts[b.id]!
              : 0.0;
          return rb.compareTo(ra);
      }
    });

    return results;
  }
}
