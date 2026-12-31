import 'enums.dart';

/// Immutable domain models mirroring the PRD data model.
/// All classes include `toMap` / `fromMap` helpers ready for Cloud Firestore.

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    this.aisle = Aisle.other,
    this.isPantryStaple = false,
  });

  final String id;
  final String name;
  final Aisle aisle;
  final bool isPantryStaple;

  Ingredient copyWith({
    String? id,
    String? name,
    Aisle? aisle,
    bool? isPantryStaple,
  }) => Ingredient(
    id: id ?? this.id,
    name: name ?? this.name,
    aisle: aisle ?? this.aisle,
    isPantryStaple: isPantryStaple ?? this.isPantryStaple,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'aisle': aisle.name,
    'isPantryStaple': isPantryStaple,
  };

  factory Ingredient.fromMap(Map<String, dynamic> map) => Ingredient(
    id: map['id'] as String,
    name: map['name'] as String,
    aisle: Aisle.fromName(map['aisle'] as String?),
    isPantryStaple: (map['isPantryStaple'] as bool?) ?? false,
  );
}

class DishIngredient {
  const DishIngredient({
    required this.id,
    required this.ingredientId,
    required this.name,
    this.quantity,
    this.unit,
    this.note,
    this.group,
    this.sortOrder = 0,
  });

  final String id;
  final String ingredientId;
  final String name;

  /// Null for "to taste" items (e.g., salt).
  final double? quantity;

  /// Normalized unit code or user-defined unit (e.g., `g`, `tsp`, `勺`, `片`).
  final String? unit;
  final String? note;
  final String? group;
  final int sortOrder;

  DishIngredient copyWith({
    String? id,
    String? ingredientId,
    String? name,
    double? quantity,
    bool clearQuantity = false,
    String? unit,
    bool clearUnit = false,
    String? note,
    String? group,
    int? sortOrder,
  }) => DishIngredient(
    id: id ?? this.id,
    ingredientId: ingredientId ?? this.ingredientId,
    name: name ?? this.name,
    quantity: clearQuantity ? null : (quantity ?? this.quantity),
    unit: clearUnit ? null : (unit ?? this.unit),
    note: note ?? this.note,
    group: group ?? this.group,
    sortOrder: sortOrder ?? this.sortOrder,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'ingredientId': ingredientId,
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'note': note,
    'group': group,
    'sortOrder': sortOrder,
  };

  factory DishIngredient.fromMap(Map<String, dynamic> map) => DishIngredient(
    id: map['id'] as String,
    ingredientId: map['ingredientId'] as String,
    name: map['name'] as String,
    quantity: (map['quantity'] as num?)?.toDouble(),
    unit: map['unit'] as String?,
    note: map['note'] as String?,
    group: map['group'] as String?,
    sortOrder: (map['sortOrder'] as int?) ?? 0,
  );
}

class RecipeStep {
  const RecipeStep({
    required this.id,
    required this.order,
    required this.text,
  });

  final String id;
  final int order;
  final String text;

  Map<String, dynamic> toMap() => {'id': id, 'order': order, 'text': text};

  factory RecipeStep.fromMap(Map<String, dynamic> map) => RecipeStep(
    id: map['id'] as String,
    order: map['order'] as int,
    text: map['text'] as String,
  );
}

class PrepTask {
  const PrepTask({
    required this.id,
    required this.text,
    required this.minutesBeforeServing,
  });

  final String id;
  final String text;
  final int minutesBeforeServing;

  Map<String, dynamic> toMap() => {
    'id': id,
    'text': text,
    'minutesBeforeServing': minutesBeforeServing,
  };

  factory PrepTask.fromMap(Map<String, dynamic> map) => PrepTask(
    id: map['id'] as String,
    text: map['text'] as String,
    minutesBeforeServing: map['minutesBeforeServing'] as int,
  );
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final CategoryType type;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'type': type.name,
  };

  factory Category.fromMap(Map<String, dynamic> map) => Category(
    id: map['id'] as String,
    name: map['name'] as String,
    type: CategoryType.values.firstWhere(
      (e) => e.name == map['type'],
      orElse: () => CategoryType.cuisine,
    ),
  );
}

class CookLog {
  const CookLog({
    required this.id,
    required this.dishId,
    required this.cookedAt,
    this.rating,
    this.notes,
    this.photoPaths = const [],
  });

  final String id;
  final String dishId;
  final DateTime cookedAt;
  final int? rating;
  final String? notes;
  final List<String> photoPaths;

  Map<String, dynamic> toMap() => {
    'id': id,
    'dishId': dishId,
    'cookedAt': cookedAt.toIso8601String(),
    'rating': rating,
    'notes': notes,
    'photoPaths': photoPaths,
  };

  factory CookLog.fromMap(Map<String, dynamic> map) => CookLog(
    id: map['id'] as String,
    dishId: map['dishId'] as String,
    cookedAt: DateTime.parse(map['cookedAt'] as String),
    rating: map['rating'] as int?,
    notes: map['notes'] as String?,
    photoPaths: List<String>.from(map['photoPaths'] as List? ?? const []),
  );
}

class Dish {
  const Dish({
    required this.id,
    required this.name,
    this.notes,
    this.servings = 2,
    this.prepMinutes,
    this.cookMinutes,
    this.source,
    this.isFavorite = false,
    this.photoUrls = const [],
    this.ingredients = const [],
    this.steps = const [],
    this.prepTasks = const [],
    this.categoryIds = const [],
    this.tags = const [],
    this.defaultCourse = Course.main,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? notes;

  /// How many people one batch feeds as the only main dish.
  final int servings;
  final int? prepMinutes;
  final int? cookMinutes;
  final String? source;
  final bool isFavorite;
  final List<String> photoUrls;
  final List<DishIngredient> ingredients;
  final List<RecipeStep> steps;
  final List<PrepTask> prepTasks;
  final List<String> categoryIds;
  final List<String> tags;
  final Course defaultCourse;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Draft-friendly indicator: true when no ingredients have been added yet.
  bool get isIncomplete => ingredients.isEmpty;

  int? get totalMinutes {
    if (prepMinutes == null && cookMinutes == null) return null;
    return (prepMinutes ?? 0) + (cookMinutes ?? 0);
  }

  Dish copyWith({
    String? id,
    String? name,
    String? notes,
    int? servings,
    int? prepMinutes,
    int? cookMinutes,
    String? source,
    bool? isFavorite,
    List<String>? photoUrls,
    List<DishIngredient>? ingredients,
    List<RecipeStep>? steps,
    List<PrepTask>? prepTasks,
    List<String>? categoryIds,
    List<String>? tags,
    Course? defaultCourse,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Dish(
    id: id ?? this.id,
    name: name ?? this.name,
    notes: notes ?? this.notes,
    servings: servings ?? this.servings,
    prepMinutes: prepMinutes ?? this.prepMinutes,
    cookMinutes: cookMinutes ?? this.cookMinutes,
    source: source ?? this.source,
    isFavorite: isFavorite ?? this.isFavorite,
    photoUrls: photoUrls ?? this.photoUrls,
    ingredients: ingredients ?? this.ingredients,
    steps: steps ?? this.steps,
    prepTasks: prepTasks ?? this.prepTasks,
    categoryIds: categoryIds ?? this.categoryIds,
    tags: tags ?? this.tags,
    defaultCourse: defaultCourse ?? this.defaultCourse,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'notes': notes,
    'servings': servings,
    'prepMinutes': prepMinutes,
    'cookMinutes': cookMinutes,
    'source': source,
    'isFavorite': isFavorite,
    'photoUrls': photoUrls,
    'ingredients': ingredients.map((e) => e.toMap()).toList(),
    'steps': steps.map((e) => e.toMap()).toList(),
    'prepTasks': prepTasks.map((e) => e.toMap()).toList(),
    'categoryIds': categoryIds,
    'tags': tags,
    'defaultCourse': defaultCourse.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Dish.fromMap(Map<String, dynamic> map) => Dish(
    id: map['id'] as String,
    name: map['name'] as String,
    notes: map['notes'] as String?,
    servings: (map['servings'] as int?) ?? 2,
    prepMinutes: map['prepMinutes'] as int?,
    cookMinutes: map['cookMinutes'] as int?,
    source: map['source'] as String?,
    isFavorite: (map['isFavorite'] as bool?) ?? false,
    photoUrls: List<String>.from(map['photoUrls'] as List? ?? const []),
    ingredients: (map['ingredients'] as List? ?? const [])
        .map((e) => DishIngredient.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList(),
    steps: (map['steps'] as List? ?? const [])
        .map((e) => RecipeStep.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList(),
    prepTasks: (map['prepTasks'] as List? ?? const [])
        .map((e) => PrepTask.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList(),
    categoryIds: List<String>.from(map['categoryIds'] as List? ?? const []),
    tags: List<String>.from(map['tags'] as List? ?? const []),
    defaultCourse: Course.fromName(map['defaultCourse'] as String?),
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
  );
}

class PlanEntry {
  const PlanEntry({
    required this.id,
    required this.dishId,
    this.date,
    this.mealSlot,
    this.course = Course.main,
    required this.servings,
    this.isLocked = false,
    this.isDone = false,
  });

  final String id;
  final String dishId;

  /// Null for dishes in the undated "To Cook" list.
  final DateTime? date;
  final String? mealSlot;
  final Course course;
  final double servings;
  final bool isLocked;
  final bool isDone;

  PlanEntry copyWith({
    String? id,
    String? dishId,
    DateTime? date,
    String? mealSlot,
    Course? course,
    double? servings,
    bool? isLocked,
    bool? isDone,
  }) => PlanEntry(
    id: id ?? this.id,
    dishId: dishId ?? this.dishId,
    date: date ?? this.date,
    mealSlot: mealSlot ?? this.mealSlot,
    course: course ?? this.course,
    servings: servings ?? this.servings,
    isLocked: isLocked ?? this.isLocked,
    isDone: isDone ?? this.isDone,
  );
}

class EventDish {
  const EventDish({
    required this.id,
    required this.dishId,
    required this.course,
    this.servingsOverride,
    this.isLocked = false,
    this.sortOrder = 0,
  });

  final String id;
  final String dishId;
  final Course course;

  /// Manually locked servings when the user fine-tunes a dish.
  final double? servingsOverride;
  final bool isLocked;
  final int sortOrder;

  EventDish copyWith({
    String? id,
    String? dishId,
    Course? course,
    double? servingsOverride,
    bool clearOverride = false,
    bool? isLocked,
    int? sortOrder,
  }) => EventDish(
    id: id ?? this.id,
    dishId: dishId ?? this.dishId,
    course: course ?? this.course,
    servingsOverride: clearOverride
        ? null
        : (servingsOverride ?? this.servingsOverride),
    isLocked: isLocked ?? this.isLocked,
    sortOrder: sortOrder ?? this.sortOrder,
  );
}

class GuestDiet {
  const GuestDiet({
    required this.id,
    required this.restriction,
    this.guestCount = 1,
  });

  final String id;
  final String restriction;
  final int guestCount;
}

class CookingEvent {
  const CookingEvent({
    required this.id,
    required this.name,
    required this.serveAt,
    required this.guestCount,
    this.appetite = Appetite.normal,
    this.notes,
    this.isTemplate = false,
    this.dishes = const [],
    this.diets = const [],
    this.postEventNotes,
    this.postEventPhotos = const [],
  });

  final String id;
  final String name;
  final DateTime serveAt;
  final int guestCount;
  final Appetite appetite;
  final String? notes;
  final bool isTemplate;
  final List<EventDish> dishes;
  final List<GuestDiet> diets;
  final String? postEventNotes;
  final List<String> postEventPhotos;
}

class ShoppingItemAmount {
  const ShoppingItemAmount({required this.quantity, this.unit});

  final double quantity;
  final String? unit;
}

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.displayName,
    this.ingredientId,
    this.aisle = Aisle.other,
    this.isPantryStaple = false,
    this.amounts = const [],
    this.toTaste = false,
    this.sourceDishNames = const [],
    this.isChecked = false,
    this.isManual = false,
  });

  final String id;
  final String displayName;
  final String? ingredientId;
  final Aisle aisle;
  final bool isPantryStaple;

  /// Multiple entries when units cannot be converted (e.g. `2 pcs + 100 g`).
  final List<ShoppingItemAmount> amounts;

  /// True if any source dish listed this ingredient without a quantity.
  final bool toTaste;
  final List<String> sourceDishNames;
  final bool isChecked;
  final bool isManual;

  ShoppingItem copyWith({
    bool? isChecked,
    List<ShoppingItemAmount>? amounts,
    List<String>? sourceDishNames,
    bool? toTaste,
  }) => ShoppingItem(
    id: id,
    displayName: displayName,
    ingredientId: ingredientId,
    aisle: aisle,
    isPantryStaple: isPantryStaple,
    amounts: amounts ?? this.amounts,
    toTaste: toTaste ?? this.toTaste,
    sourceDishNames: sourceDishNames ?? this.sourceDishNames,
    isChecked: isChecked ?? this.isChecked,
    isManual: isManual,
  );
}

class ShoppingList {
  const ShoppingList({
    required this.id,
    required this.createdAt,
    this.rangeStart,
    this.rangeEnd,
    this.items = const [],
  });

  final String id;
  final DateTime createdAt;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;
  final List<ShoppingItem> items;
}

/// Per-user settings (household size is set per user, defaults to 3).
class UserSettings {
  const UserSettings({
    required this.userId,
    this.householdSize = 3,
    this.defaultAppetite = Appetite.normal,
    this.unitDisplay = UnitDisplay.mixed,
    this.mealSlots = const ['Breakfast', 'Lunch', 'Dinner'],
  });

  final String userId;
  final int householdSize;
  final Appetite defaultAppetite;
  final UnitDisplay unitDisplay;
  final List<String> mealSlots;

  UserSettings copyWith({
    int? householdSize,
    Appetite? defaultAppetite,
    UnitDisplay? unitDisplay,
    List<String>? mealSlots,
  }) => UserSettings(
    userId: userId,
    householdSize: (householdSize ?? this.householdSize).clamp(1, 20),
    defaultAppetite: defaultAppetite ?? this.defaultAppetite,
    unitDisplay: unitDisplay ?? this.unitDisplay,
    mealSlots: mealSlots ?? this.mealSlots,
  );

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'householdSize': householdSize,
    'defaultAppetite': defaultAppetite.name,
    'unitDisplay': unitDisplay.name,
    'mealSlots': mealSlots,
  };

  factory UserSettings.fromMap(Map<String, dynamic> map) => UserSettings(
    userId: map['userId'] as String,
    householdSize: ((map['householdSize'] as int?) ?? 3).clamp(1, 20),
    defaultAppetite: Appetite.fromName(map['defaultAppetite'] as String?),
    unitDisplay: UnitDisplay.fromName(map['unitDisplay'] as String?),
    mealSlots: List<String>.from(
      map['mealSlots'] as List? ?? const ['Breakfast', 'Lunch', 'Dinner'],
    ),
  );
}
