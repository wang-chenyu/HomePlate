/// Shared domain enums for Home Plate.
library;

/// Grocery aisle used to group shopping list items.
enum Aisle {
  produce('Produce'),
  meatAndSeafood('Meat & Seafood'),
  dairy('Dairy'),
  pantry('Pantry'),
  spices('Spices'),
  frozen('Frozen'),
  other('Other');

  const Aisle(this.label);
  final String label;

  static Aisle fromName(String? value) => Aisle.values.firstWhere(
    (e) => e.name == value,
    orElse: () => Aisle.other,
  );
}

/// Classification dimension for recipe book categories.
enum CategoryType {
  mealType('Meal Type'),
  course('Course'),
  cuisine('Cuisine');

  const CategoryType(this.label);
  final String label;
}

/// Course used in event menus and the portion scaling model.
enum Course {
  appetizer('Appetizer', isShared: true, weight: 0.5),
  main('Main', isShared: true, weight: 1.0),
  side('Side', isShared: true, weight: 0.6),
  soup('Soup', isShared: true, weight: 0.6),
  staple('Staple', isShared: false, weight: 1.0),
  dessert('Dessert', isShared: false, weight: 1.0),
  drink('Drink', isShared: false, weight: 1.0);

  const Course(
    this.label, {
    required this.isShared,
    required this.weight,
  });

  final String label;

  /// Shared dishes split the event's food budget.
  /// Non-shared dishes (staple, dessert, drink) scale 1:1 per person.
  final bool isShared;

  /// Relative share weight for shared dishes in the portion model.
  final double weight;

  static Course fromName(String? value) => Course.values.firstWhere(
    (e) => e.name == value,
    orElse: () => Course.main,
  );
}

/// Appetite multiplier for meals and hosted events.
enum Appetite {
  light('Light', 0.8),
  normal('Normal', 1.0),
  hearty('Hearty', 1.25);

  const Appetite(this.label, this.multiplier);
  final String label;
  final double multiplier;

  static Appetite fromName(String? value) => Appetite.values.firstWhere(
    (e) => e.name == value,
    orElse: () => Appetite.normal,
  );
}

/// User preference for displaying units.
enum UnitDisplay {
  mixed('Mixed'),
  metric('Metric'),
  us('US');

  const UnitDisplay(this.label);
  final String label;

  static UnitDisplay fromName(String? value) => UnitDisplay.values.firstWhere(
    (e) => e.name == value,
    orElse: () => UnitDisplay.mixed,
  );
}

/// Default meal slots for the weekly planner.
enum MealSlot {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner');

  const MealSlot(this.label);
  final String label;
}
