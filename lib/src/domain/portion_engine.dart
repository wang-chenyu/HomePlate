import 'dart:math' as math;

import '../models/enums.dart';
import '../models/models.dart';

/// Calculated portion for a single dish in an event or multi-dish meal.
class DishPortion {
  const DishPortion({
    required this.eventDishId,
    required this.dishId,
    required this.course,
    required this.suggestedServings,
    required this.effectiveServings,
    required this.baseServings,
    required this.isLocked,
  });

  final String eventDishId;
  final String dishId;
  final Course course;
  final double suggestedServings;
  final double effectiveServings;
  final int baseServings;
  final bool isLocked;

  /// Multiplier to apply to the recipe's ingredient quantities.
  double get scaleFactor =>
      baseServings > 0 ? effectiveServings / baseServings : 1.0;
}

/// Implements the Home Plate portion model (PRD section 6.6).
class PortionEngine {
  const PortionEngine._();

  /// Total food budget (in servings) for shared dishes:
  ///   people * appetite * (1 + 0.15 * (sharedCount - 1)), capped at 2 * people.
  static double sharedBudget({
    required int people,
    required Appetite appetite,
    required int sharedDishCount,
  }) {
    if (people <= 0 || sharedDishCount <= 0) return 0;
    final raw =
        people * appetite.multiplier * (1 + 0.15 * (sharedDishCount - 1));
    return math.min(raw, people * 2.0);
  }

  /// Calculates portions for all dishes in an event (or a multi-dish meal).
  static List<DishPortion> calculateEventPortions({
    required int people,
    required Appetite appetite,
    required List<EventDish> eventDishes,
    required Map<String, Dish> dishesById,
  }) {
    if (eventDishes.isEmpty) return const [];

    final sharedDishes = eventDishes.where((d) => d.course.isShared).toList();
    final totalWeight = sharedDishes.fold<double>(
      0,
      (sum, d) => sum + d.course.weight,
    );
    final budget = sharedBudget(
      people: people,
      appetite: appetite,
      sharedDishCount: sharedDishes.length,
    );

    return eventDishes.map((ed) {
      final base = dishesById[ed.dishId]?.servings ?? 2;
      final suggested = ed.course.isShared
          ? (totalWeight > 0 ? budget * (ed.course.weight / totalWeight) : 0.0)
          : people.toDouble();
      final effective = (ed.isLocked && ed.servingsOverride != null)
          ? ed.servingsOverride!
          : suggested;
      return DishPortion(
        eventDishId: ed.id,
        dishId: ed.dishId,
        course: ed.course,
        suggestedServings: suggested,
        effectiveServings: effective,
        baseServings: base,
        isLocked: ed.isLocked,
      );
    }).toList();
  }

  /// Returns a course summary count for checking menu balance.
  static Map<Course, int> courseSummary(List<EventDish> eventDishes) {
    final counts = <Course, int>{};
    for (final ed in eventDishes) {
      counts[ed.course] = (counts[ed.course] ?? 0) + 1;
    }
    return counts;
  }
}
