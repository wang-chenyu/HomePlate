import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/portion_engine.dart';
import '../domain/search_index.dart';
import '../domain/shopping_list_engine.dart';
import '../models/enums.dart';
import '../models/models.dart';

const _uuid = Uuid();

/// Complete in-memory application state for Home Plate.
/// Designed so repositories can be swapped to Cloud Firestore without changing UI.
class AppState {
  const AppState({
    required this.settings,
    required this.ingredients,
    required this.categories,
    required this.dishes,
    required this.planEntries,
    required this.events,
    required this.cookLogs,
    required this.shoppingList,
    this.managedTags = const [],
    this.filter = const DishFilter(),
  });

  final UserSettings settings;
  final Map<String, Ingredient> ingredients;
  final List<Category> categories;
  final List<Dish> dishes;
  final List<PlanEntry> planEntries;
  final List<CookingEvent> events;
  final List<CookLog> cookLogs;
  final ShoppingList shoppingList;
  final List<String> managedTags;
  final DishFilter filter;

  Map<String, Dish> get dishesById => {for (final d in dishes) d.id: d};

  List<Dish> get filteredDishes =>
      SearchIndex.search(dishes, filter, cookLogs: cookLogs);

  Set<String> get allTags => {
    ...managedTags,
    for (final d in dishes) ...d.tags,
  };

  AppState copyWith({
    UserSettings? settings,
    Map<String, Ingredient>? ingredients,
    List<Category>? categories,
    List<Dish>? dishes,
    List<PlanEntry>? planEntries,
    List<CookingEvent>? events,
    List<CookLog>? cookLogs,
    ShoppingList? shoppingList,
    List<String>? managedTags,
    DishFilter? filter,
  }) => AppState(
    settings: settings ?? this.settings,
    ingredients: ingredients ?? this.ingredients,
    categories: categories ?? this.categories,
    dishes: dishes ?? this.dishes,
    planEntries: planEntries ?? this.planEntries,
    events: events ?? this.events,
    cookLogs: cookLogs ?? this.cookLogs,
    shoppingList: shoppingList ?? this.shoppingList,
    managedTags: managedTags ?? this.managedTags,
    filter: filter ?? this.filter,
  );
}

final appStateProvider = NotifierProvider<AppStateNotifier, AppState>(
  AppStateNotifier.new,
);

class AppStateNotifier extends Notifier<AppState> {
  @override
  AppState build() => _seedState();

  // ---- Search & Filter ----

  void updateFilter({
    String? query,
    Set<String>? categoryIds,
    Set<Course>? courses,
    Set<String>? tags,
    bool? favoritesOnly,
    int? maxTotalMinutes,
    bool clearMaxTime = false,
    DishSort? sort,
  }) {
    final cur = state.filter;
    state = state.copyWith(
      filter: DishFilter(
        query: query ?? cur.query,
        categoryIds: categoryIds ?? cur.categoryIds,
        courses: courses ?? cur.courses,
        tags: tags ?? cur.tags,
        favoritesOnly: favoritesOnly ?? cur.favoritesOnly,
        maxTotalMinutes: clearMaxTime
            ? null
            : (maxTotalMinutes ?? cur.maxTotalMinutes),
        ingredientIds: cur.ingredientIds,
        sort: sort ?? cur.sort,
      ),
    );
  }

  void clearFilters() {
    state = state.copyWith(
      filter: DishFilter(query: state.filter.query, sort: state.filter.sort),
    );
  }

  // ---- Dishes ----

  void addDish({
    required String name,
    int servings = 2,
    Course defaultCourse = Course.main,
    int? prepMinutes,
    int? cookMinutes,
    String? notes,
    List<String> photoUrls = const [],
    List<String> tags = const [],
    List<DishIngredient> ingredients = const [],
    List<RecipeStep> steps = const [],
  }) {
    final now = DateTime.now();
    final updatedIngredients = Map<String, Ingredient>.from(state.ingredients);

    final linkedIngredients = ingredients.map((line) {
      if (line.ingredientId.isNotEmpty &&
          updatedIngredients.containsKey(line.ingredientId)) {
        return line;
      }
      final existing = updatedIngredients.values.where(
        (i) => i.name.toLowerCase() == line.name.trim().toLowerCase(),
      );
      if (existing.isNotEmpty) {
        return line.copyWith(ingredientId: existing.first.id);
      }
      final id = _uuid.v4();
      updatedIngredients[id] = Ingredient(
        id: id,
        name: line.name.trim(),
        aisle: Aisle.other,
      );
      return line.copyWith(ingredientId: id);
    }).toList();

    final dish = Dish(
      id: _uuid.v4(),
      name: name.trim(),
      servings: servings.clamp(1, 50),
      defaultCourse: defaultCourse,
      prepMinutes: prepMinutes,
      cookMinutes: cookMinutes,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      photoUrls: photoUrls,
      tags: tags,
      ingredients: linkedIngredients,
      steps: steps,
      createdAt: now,
      updatedAt: now,
    );

    final nextManaged = <String>{...state.managedTags, ...tags}.toList()..sort();

    state = state.copyWith(
      ingredients: updatedIngredients,
      dishes: [dish, ...state.dishes],
      managedTags: nextManaged,
    );
  }

  void updateDish({
    required String dishId,
    required String name,
    int servings = 2,
    Course defaultCourse = Course.main,
    int? prepMinutes,
    int? cookMinutes,
    String? notes,
    List<String>? photoUrls,
    List<String> tags = const [],
    List<DishIngredient> ingredients = const [],
    List<RecipeStep> steps = const [],
  }) {
    final existingDish = state.dishesById[dishId];
    if (existingDish == null) return;
    final now = DateTime.now();
    final updatedIngredients = Map<String, Ingredient>.from(state.ingredients);

    final linkedIngredients = ingredients.map((line) {
      if (line.ingredientId.isNotEmpty &&
          updatedIngredients.containsKey(line.ingredientId)) {
        return line;
      }
      final existing = updatedIngredients.values.where(
        (i) => i.name.toLowerCase() == line.name.trim().toLowerCase(),
      );
      if (existing.isNotEmpty) {
        return line.copyWith(ingredientId: existing.first.id);
      }
      final id = _uuid.v4();
      updatedIngredients[id] = Ingredient(
        id: id,
        name: line.name.trim(),
        aisle: Aisle.other,
      );
      return line.copyWith(ingredientId: id);
    }).toList();

    final updated = Dish(
      id: existingDish.id,
      name: name.trim(),
      servings: servings.clamp(1, 50),
      defaultCourse: defaultCourse,
      prepMinutes: prepMinutes,
      cookMinutes: cookMinutes,
      source: existingDish.source,
      isFavorite: existingDish.isFavorite,
      photoUrls: photoUrls ?? existingDish.photoUrls,
      categoryIds: existingDish.categoryIds,
      prepTasks: existingDish.prepTasks,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      tags: tags,
      ingredients: linkedIngredients,
      steps: steps,
      createdAt: existingDish.createdAt,
      updatedAt: now,
    );

    final nextManaged = <String>{...state.managedTags, ...tags}.toList()..sort();

    state = state.copyWith(
      ingredients: updatedIngredients,
      dishes: state.dishes.map((d) => d.id == dishId ? updated : d).toList(),
      managedTags: nextManaged,
    );
  }

  void setDishCoverPhoto(String dishId, String? path) {
    final dishes = state.dishes.map((d) {
      if (d.id != dishId) return d;
      if (path == null || path.isEmpty) {
        return d.copyWith(photoUrls: const []);
      }
      final rest = d.photoUrls.length > 1 ? d.photoUrls.sublist(1) : <String>[];
      return d.copyWith(photoUrls: [path, ...rest]);
    }).toList();
    state = state.copyWith(dishes: dishes);
  }

  // ---- Tags ----

  void addTag(String rawTag) {
    final tag = rawTag.trim();
    if (tag.isEmpty) return;
    if (state.allTags.any((t) => t.toLowerCase() == tag.toLowerCase())) return;
    final next = [...state.managedTags, tag]..sort();
    state = state.copyWith(managedTags: next);
  }

  void renameTag(String oldTag, String rawNewTag) {
    final newTag = rawNewTag.trim();
    if (newTag.isEmpty || newTag == oldTag) return;

    final nextManaged = <String>{
      for (final t in state.allTags) t == oldTag ? newTag : t,
    }.toList()
      ..sort();

    final nextDishes = state.dishes.map((d) {
      if (!d.tags.contains(oldTag)) return d;
      final updated = <String>{
        for (final t in d.tags) t == oldTag ? newTag : t,
      }.toList();
      return d.copyWith(tags: updated);
    }).toList();

    final nextFilterTags = <String>{
      for (final t in state.filter.tags) t == oldTag ? newTag : t,
    };

    state = state.copyWith(
      managedTags: nextManaged,
      dishes: nextDishes,
      filter: DishFilter(
        query: state.filter.query,
        categoryIds: state.filter.categoryIds,
        courses: state.filter.courses,
        tags: nextFilterTags,
        favoritesOnly: state.filter.favoritesOnly,
        maxTotalMinutes: state.filter.maxTotalMinutes,
        ingredientIds: state.filter.ingredientIds,
        sort: state.filter.sort,
      ),
    );
  }

  void deleteTag(String tag) {
    final nextManaged = state.allTags.where((t) => t != tag).toList()..sort();
    final nextDishes = state.dishes
        .map(
          (d) => d.tags.contains(tag)
              ? d.copyWith(tags: d.tags.where((t) => t != tag).toList())
              : d,
        )
        .toList();
    final nextFilterTags = state.filter.tags.where((t) => t != tag).toSet();

    state = state.copyWith(
      managedTags: nextManaged,
      dishes: nextDishes,
      filter: DishFilter(
        query: state.filter.query,
        categoryIds: state.filter.categoryIds,
        courses: state.filter.courses,
        tags: nextFilterTags,
        favoritesOnly: state.filter.favoritesOnly,
        maxTotalMinutes: state.filter.maxTotalMinutes,
        ingredientIds: state.filter.ingredientIds,
        sort: state.filter.sort,
      ),
    );
  }

  void toggleDishTag(String dishId, String rawTag) {
    final tag = rawTag.trim();
    if (tag.isEmpty) return;

    final nextManaged = <String>{...state.allTags, tag}.toList()..sort();
    final nextDishes = state.dishes.map((d) {
      if (d.id != dishId) return d;
      final tags = List<String>.from(d.tags);
      if (tags.contains(tag)) {
        tags.remove(tag);
      } else {
        tags.add(tag);
      }
      return d.copyWith(tags: tags);
    }).toList();

    state = state.copyWith(managedTags: nextManaged, dishes: nextDishes);
  }

  void toggleFavorite(String dishId) {
    final dishes = state.dishes
        .map((d) => d.id == dishId ? d.copyWith(isFavorite: !d.isFavorite) : d)
        .toList();
    state = state.copyWith(dishes: dishes);
  }

  void duplicateDish(String dishId) {
    final orig = state.dishesById[dishId];
    if (orig == null) return;
    final now = DateTime.now();
    final copy = orig.copyWith(
      id: _uuid.v4(),
      name: '${orig.name} (Copy)',
      isFavorite: false,
      createdAt: now,
      updatedAt: now,
    );
    state = state.copyWith(dishes: [copy, ...state.dishes]);
  }

  void deleteDish(String dishId) {
    state = state.copyWith(
      dishes: state.dishes.where((d) => d.id != dishId).toList(),
      planEntries: state.planEntries.where((p) => p.dishId != dishId).toList(),
      cookLogs: state.cookLogs.where((c) => c.dishId != dishId).toList(),
      events: state.events
          .map(
            (e) => CookingEvent(
              id: e.id,
              name: e.name,
              serveAt: e.serveAt,
              guestCount: e.guestCount,
              appetite: e.appetite,
              notes: e.notes,
              isTemplate: e.isTemplate,
              diets: e.diets,
              postEventNotes: e.postEventNotes,
              postEventPhotos: e.postEventPhotos,
              dishes: e.dishes.where((ed) => ed.dishId != dishId).toList(),
            ),
          )
          .toList(),
    );
  }

  // ---- Cook History & Ratings ----

  void addCookLog({
    required String dishId,
    DateTime? cookedAt,
    int? rating,
    String? notes,
  }) {
    final trimmed = notes?.trim();
    final log = CookLog(
      id: _uuid.v4(),
      dishId: dishId,
      cookedAt: cookedAt ?? DateTime.now(),
      rating: rating?.clamp(1, 5),
      notes: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
    );
    state = state.copyWith(cookLogs: [log, ...state.cookLogs]);
  }

  void deleteCookLog(String logId) {
    state = state.copyWith(
      cookLogs: state.cookLogs.where((l) => l.id != logId).toList(),
    );
  }

  // ---- Meal Plan ("To Cook" & Weekly) ----

  void addToPlan(String dishId, {DateTime? date, String? mealSlot}) {
    final dish = state.dishesById[dishId];
    if (dish == null) return;
    final entry = PlanEntry(
      id: _uuid.v4(),
      dishId: dishId,
      date: date,
      mealSlot: mealSlot,
      course: dish.defaultCourse,
      servings: state.settings.householdSize.toDouble(),
    );
    state = state.copyWith(planEntries: [...state.planEntries, entry]);
  }

  void removePlanEntry(String entryId) {
    state = state.copyWith(
      planEntries: state.planEntries.where((p) => p.id != entryId).toList(),
    );
  }

  void togglePlanDone(String entryId) {
    state = state.copyWith(
      planEntries: state.planEntries
          .map((p) => p.id == entryId ? p.copyWith(isDone: !p.isDone) : p)
          .toList(),
    );
  }

  // ---- Events ----

  String addEvent({
    required String name,
    required DateTime serveAt,
    int? guestCount,
    Appetite? appetite,
    String? notes,
  }) {
    final id = _uuid.v4();
    final event = CookingEvent(
      id: id,
      name: name.trim(),
      serveAt: serveAt,
      guestCount: (guestCount ?? state.settings.householdSize).clamp(1, 50),
      appetite: appetite ?? state.settings.defaultAppetite,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
    );
    state = state.copyWith(events: [event, ...state.events]);
    return id;
  }

  /// Reuses an existing (usually past) event's menu, guest count, and appetite
  /// as a new upcoming event.
  String duplicateEvent(String eventId) {
    final orig = state.events.where((e) => e.id == eventId).firstOrNull;
    if (orig == null) return '';
    final now = DateTime.now();
    final nextDate = DateTime(
      now.year,
      now.month,
      now.day + 7,
      orig.serveAt.hour,
      orig.serveAt.minute,
    );
    final id = _uuid.v4();
    final copy = CookingEvent(
      id: id,
      name: '${orig.name} (Again)',
      serveAt: nextDate,
      guestCount: orig.guestCount,
      appetite: orig.appetite,
      notes: orig.postEventNotes != null
          ? 'Note from last time: ${orig.postEventNotes}'
          : orig.notes,
      diets: orig.diets,
      dishes: [
        for (var i = 0; i < orig.dishes.length; i++)
          EventDish(
            id: _uuid.v4(),
            dishId: orig.dishes[i].dishId,
            course: orig.dishes[i].course,
            servingsOverride: orig.dishes[i].servingsOverride,
            isLocked: orig.dishes[i].isLocked,
            sortOrder: i,
          ),
      ],
    );
    state = state.copyWith(events: [copy, ...state.events]);
    return id;
  }

  void deleteEvent(String eventId) {
    state = state.copyWith(
      events: state.events.where((e) => e.id != eventId).toList(),
    );
  }

  void updateEventPostNotes(String eventId, String notes) {
    final trimmed = notes.trim();
    state = state.copyWith(
      events: state.events
          .map(
            (e) => e.id == eventId
                ? _copyEvent(
                    e,
                    postEventNotes: trimmed.isEmpty ? null : trimmed,
                    clearPostNotes: trimmed.isEmpty,
                  )
                : e,
          )
          .toList(),
    );
  }

  void updateEventGuestCount(String eventId, int guests) {
    final clamped = guests.clamp(1, 50);
    state = state.copyWith(
      events: state.events
          .map((e) => e.id == eventId ? _copyEvent(e, guestCount: clamped) : e)
          .toList(),
    );
  }

  void updateEventAppetite(String eventId, Appetite appetite) {
    state = state.copyWith(
      events: state.events
          .map((e) => e.id == eventId ? _copyEvent(e, appetite: appetite) : e)
          .toList(),
    );
  }

  void setEventDishOverride(
    String eventId,
    String eventDishId,
    double? servings,
  ) {
    state = state.copyWith(
      events: state.events.map((e) {
        if (e.id != eventId) return e;
        return _copyEvent(
          e,
          dishes: e.dishes.map((ed) {
            if (ed.id != eventDishId) return ed;
            if (servings == null) {
              return ed.copyWith(clearOverride: true, isLocked: false);
            }
            return ed.copyWith(
              servingsOverride: servings.clamp(0.5, 100),
              isLocked: true,
            );
          }).toList(),
        );
      }).toList(),
    );
  }

  void addDishToEvent(String eventId, String dishId) {
    final dish = state.dishesById[dishId];
    if (dish == null) return;
    state = state.copyWith(
      events: state.events.map((e) {
        if (e.id != eventId) return e;
        final next = EventDish(
          id: _uuid.v4(),
          dishId: dishId,
          course: dish.defaultCourse,
          sortOrder: e.dishes.length,
        );
        return _copyEvent(e, dishes: [...e.dishes, next]);
      }).toList(),
    );
  }

  void removeDishFromEvent(String eventId, String eventDishId) {
    state = state.copyWith(
      events: state.events.map((e) {
        if (e.id != eventId) return e;
        return _copyEvent(
          e,
          dishes: e.dishes.where((ed) => ed.id != eventDishId).toList(),
        );
      }).toList(),
    );
  }

  static CookingEvent _copyEvent(
    CookingEvent e, {
    int? guestCount,
    Appetite? appetite,
    List<EventDish>? dishes,
    String? postEventNotes,
    bool clearPostNotes = false,
  }) => CookingEvent(
    id: e.id,
    name: e.name,
    serveAt: e.serveAt,
    guestCount: guestCount ?? e.guestCount,
    appetite: appetite ?? e.appetite,
    notes: e.notes,
    isTemplate: e.isTemplate,
    dishes: dishes ?? e.dishes,
    diets: e.diets,
    postEventNotes: clearPostNotes
        ? null
        : (postEventNotes ?? e.postEventNotes),
    postEventPhotos: e.postEventPhotos,
  );

  // ---- Shopping List ----

  void regenerateShoppingList({
    bool includePlan = true,
    bool includeEvents = true,
  }) {
    final sources = <ShoppingSource>[];
    final byId = state.dishesById;

    if (includePlan) {
      for (final p in state.planEntries.where((e) => !e.isDone)) {
        final dish = byId[p.dishId];
        if (dish == null) continue;
        final scale = dish.servings > 0 ? p.servings / dish.servings : 1.0;
        sources.add(ShoppingSource(dish: dish, scaleFactor: scale));
      }
    }

    if (includeEvents) {
      final now = DateTime.now();
      final upcomingEvents = state.events.where((ev) => !ev.serveAt.isBefore(now));
      for (final ev in upcomingEvents) {
        final portions = PortionEngine.calculateEventPortions(
          people: ev.guestCount,
          appetite: ev.appetite,
          eventDishes: ev.dishes,
          dishesById: byId,
        );
        for (final p in portions) {
          final dish = byId[p.dishId];
          if (dish == null) continue;
          sources.add(ShoppingSource(dish: dish, scaleFactor: p.scaleFactor));
        }
      }
    }

    final next = ShoppingListEngine.generate(
      sources: sources,
      ingredientsById: state.ingredients,
      previousItems: state.shoppingList.items,
    );
    state = state.copyWith(shoppingList: next);
  }

  void toggleShoppingItem(String itemId) {
    final items = state.shoppingList.items
        .map((i) => i.id == itemId ? i.copyWith(isChecked: !i.isChecked) : i)
        .toList();
    state = state.copyWith(
      shoppingList: ShoppingList(
        id: state.shoppingList.id,
        createdAt: state.shoppingList.createdAt,
        items: items,
      ),
    );
  }

  void addManualShoppingItem(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final item = ShoppingItem(
      id: _uuid.v4(),
      displayName: trimmed,
      aisle: Aisle.other,
      isManual: true,
    );
    state = state.copyWith(
      shoppingList: ShoppingList(
        id: state.shoppingList.id,
        createdAt: state.shoppingList.createdAt,
        items: [...state.shoppingList.items, item],
      ),
    );
  }

  // ---- Settings ----

  void updateHouseholdSize(int size) {
    state = state.copyWith(
      settings: state.settings.copyWith(householdSize: size),
    );
  }

  void updateDefaultAppetite(Appetite appetite) {
    state = state.copyWith(
      settings: state.settings.copyWith(defaultAppetite: appetite),
    );
  }

  void updateUnitDisplay(UnitDisplay unitDisplay) {
    state = state.copyWith(
      settings: state.settings.copyWith(unitDisplay: unitDisplay),
    );
  }

  // ---- Sample seed data ----

  static AppState _seedState() {
    final now = DateTime.now();

    final ingredients = <String, Ingredient>{
      'tofu': const Ingredient(
        id: 'tofu',
        name: 'Soft Tofu (嫩豆腐)',
        aisle: Aisle.produce,
      ),
      'pork_mince': const Ingredient(
        id: 'pork_mince',
        name: 'Ground Pork',
        aisle: Aisle.meatAndSeafood,
      ),
      'pork_belly': const Ingredient(
        id: 'pork_belly',
        name: 'Pork Belly',
        aisle: Aisle.meatAndSeafood,
      ),
      'bok_choy': const Ingredient(
        id: 'bok_choy',
        name: 'Bok Choy',
        aisle: Aisle.produce,
      ),
      'garlic': const Ingredient(
        id: 'garlic',
        name: 'Garlic',
        aisle: Aisle.produce,
      ),
      'tomato': const Ingredient(
        id: 'tomato',
        name: 'Tomato',
        aisle: Aisle.produce,
      ),
      'egg': const Ingredient(
        id: 'egg',
        name: 'Eggs',
        aisle: Aisle.dairy,
      ),
      'rice': const Ingredient(
        id: 'rice',
        name: 'Jasmine Rice',
        aisle: Aisle.pantry,
      ),
      'doubanjiang': const Ingredient(
        id: 'doubanjiang',
        name: 'Doubanjiang (豆瓣酱)',
        aisle: Aisle.pantry,
      ),
      'soy_sauce': const Ingredient(
        id: 'soy_sauce',
        name: 'Soy Sauce',
        aisle: Aisle.spices,
        isPantryStaple: true,
      ),
      'salt': const Ingredient(
        id: 'salt',
        name: 'Salt',
        aisle: Aisle.spices,
        isPantryStaple: true,
      ),
      'scallion': const Ingredient(
        id: 'scallion',
        name: 'Scallion',
        aisle: Aisle.produce,
      ),
    };

    const categories = [
      Category(id: 'c_chinese', name: 'Chinese', type: CategoryType.cuisine),
      Category(id: 'c_dinner', name: 'Dinner', type: CategoryType.mealType),
      Category(id: 'c_quick', name: 'Lunch', type: CategoryType.mealType),
    ];

    final mapo = Dish(
      id: 'd_mapo',
      name: '麻婆豆腐 (Mapo Tofu)',
      servings: 3,
      prepMinutes: 10,
      cookMinutes: 15,
      isFavorite: true,
      defaultCourse: Course.main,
      categoryIds: const ['c_chinese', 'c_dinner'],
      tags: const ['spicy', 'quick'],
      notes: 'Simmer tofu gently so the cubes stay intact.',
      ingredients: const [
        DishIngredient(
          id: 'mi1',
          ingredientId: 'tofu',
          name: 'Soft Tofu (嫩豆腐)',
          quantity: 400,
          unit: 'g',
        ),
        DishIngredient(
          id: 'mi2',
          ingredientId: 'pork_mince',
          name: 'Ground Pork',
          quantity: 150,
          unit: 'g',
        ),
        DishIngredient(
          id: 'mi3',
          ingredientId: 'doubanjiang',
          name: 'Doubanjiang (豆瓣酱)',
          quantity: 2,
          unit: 'tbsp',
        ),
        DishIngredient(
          id: 'mi4',
          ingredientId: 'garlic',
          name: 'Garlic',
          quantity: 3,
          unit: 'clove',
          note: 'minced',
        ),
        DishIngredient(
          id: 'mi5',
          ingredientId: 'scallion',
          name: 'Scallion',
          quantity: 1,
          unit: 'bunch',
        ),
        DishIngredient(
          id: 'mi6',
          ingredientId: 'soy_sauce',
          name: 'Soy Sauce',
          quantity: 1,
          unit: 'tbsp',
        ),
      ],
      steps: const [
        RecipeStep(id: 'ms1', order: 1, text: 'Cube tofu and blanch in salted water.'),
        RecipeStep(id: 'ms2', order: 2, text: 'Brown ground pork with garlic and doubanjiang.'),
        RecipeStep(id: 'ms3', order: 3, text: 'Add water, soy sauce, and tofu. Simmer 6 min.'),
        RecipeStep(id: 'ms4', order: 4, text: 'Thicken lightly and top with scallions.'),
      ],
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now,
    );

    final braisedPork = Dish(
      id: 'd_braised_pork',
      name: 'Braised Pork Belly (红烧肉)',
      servings: 4,
      prepMinutes: 15,
      cookMinutes: 75,
      isFavorite: true,
      defaultCourse: Course.main,
      categoryIds: const ['c_chinese', 'c_dinner'],
      tags: const ['weekend', 'crowd-pleaser'],
      ingredients: const [
        DishIngredient(
          id: 'bp1',
          ingredientId: 'pork_belly',
          name: 'Pork Belly',
          quantity: 0.7,
          unit: 'kg',
        ),
        DishIngredient(
          id: 'bp2',
          ingredientId: 'garlic',
          name: 'Garlic',
          quantity: 4,
          unit: 'clove',
        ),
        DishIngredient(
          id: 'bp3',
          ingredientId: 'soy_sauce',
          name: 'Soy Sauce',
          quantity: 3,
          unit: 'tbsp',
        ),
      ],
      steps: const [
        RecipeStep(id: 'bs1', order: 1, text: 'Blanch pork belly cubes for 5 minutes.'),
        RecipeStep(id: 'bs2', order: 2, text: 'Caramelize sugar, sear pork, add soy sauce & water.'),
        RecipeStep(id: 'bs3', order: 3, text: 'Simmer low until glossy and tender (~60 min).'),
      ],
      createdAt: now.subtract(const Duration(days: 3)),
      updatedAt: now,
    );

    final bokChoy = Dish(
      id: 'd_bok_choy',
      name: 'Garlic Bok Choy',
      servings: 3,
      prepMinutes: 5,
      cookMinutes: 6,
      defaultCourse: Course.side,
      categoryIds: const ['c_chinese', 'c_dinner'],
      tags: const ['quick', 'vegetarian'],
      ingredients: const [
        DishIngredient(
          id: 'bc1',
          ingredientId: 'bok_choy',
          name: 'Bok Choy',
          quantity: 450,
          unit: 'g',
        ),
        DishIngredient(
          id: 'bc2',
          ingredientId: 'garlic',
          name: 'Garlic',
          quantity: 3,
          unit: 'clove',
          note: 'sliced',
        ),
        DishIngredient(
          id: 'bc3',
          ingredientId: 'salt',
          name: 'Salt',
        ),
      ],
      steps: const [
        RecipeStep(id: 'bcs1', order: 1, text: 'Stir-fry garlic until fragrant.'),
        RecipeStep(id: 'bcs2', order: 2, text: 'Toss bok choy over high heat until crisp-tender.'),
      ],
      createdAt: now.subtract(const Duration(days: 2)),
      updatedAt: now,
    );

    final tomatoEgg = Dish(
      id: 'd_tomato_egg',
      name: 'Tomato Egg Soup (西红柿蛋汤)',
      servings: 3,
      prepMinutes: 5,
      cookMinutes: 10,
      defaultCourse: Course.soup,
      categoryIds: const ['c_chinese', 'c_quick'],
      tags: const ['quick', 'vegetarian'],
      ingredients: const [
        DishIngredient(
          id: 'te1',
          ingredientId: 'tomato',
          name: 'Tomato',
          quantity: 2,
          unit: 'pcs',
        ),
        DishIngredient(
          id: 'te2',
          ingredientId: 'egg',
          name: 'Eggs',
          quantity: 2,
          unit: 'pcs',
        ),
        DishIngredient(
          id: 'te3',
          ingredientId: 'scallion',
          name: 'Scallion',
          quantity: 1,
          unit: 'bunch',
        ),
        DishIngredient(
          id: 'te4',
          ingredientId: 'salt',
          name: 'Salt',
        ),
      ],
      steps: const [
        RecipeStep(id: 'tes1', order: 1, text: 'Sauté tomatoes until soft, add water and simmer.'),
        RecipeStep(id: 'tes2', order: 2, text: 'Drizzle beaten eggs in slowly and garnish.'),
      ],
      createdAt: now.subtract(const Duration(days: 1)),
      updatedAt: now,
    );

    final rice = Dish(
      id: 'd_rice',
      name: 'Steamed Jasmine Rice',
      servings: 3,
      prepMinutes: 2,
      cookMinutes: 20,
      defaultCourse: Course.staple,
      tags: const ['staple'],
      ingredients: const [
        DishIngredient(
          id: 'r1',
          ingredientId: 'rice',
          name: 'Jasmine Rice',
          quantity: 1.5,
          unit: 'cup',
        ),
      ],
      steps: const [
        RecipeStep(id: 'rs1', order: 1, text: 'Rinse rice twice and cook in rice cooker.'),
      ],
      createdAt: now.subtract(const Duration(days: 4)),
      updatedAt: now,
    );

    final dishes = [mapo, braisedPork, bokChoy, tomatoEgg, rice];
    final byId = {for (final d in dishes) d.id: d};

    final planEntries = [
      PlanEntry(
        id: 'p1',
        dishId: mapo.id,
        date: now,
        mealSlot: 'Dinner',
        course: Course.main,
        servings: 3,
      ),
      PlanEntry(
        id: 'p2',
        dishId: bokChoy.id,
        date: now,
        mealSlot: 'Dinner',
        course: Course.side,
        servings: 3,
      ),
      PlanEntry(
        id: 'p3',
        dishId: tomatoEgg.id,
        course: Course.soup,
        servings: 3,
      ),
    ];

    final event = CookingEvent(
      id: 'ev1',
      name: 'Weekend Dinner Party',
      serveAt: DateTime(now.year, now.month, now.day + 4, 18, 30),
      guestCount: 6,
      appetite: Appetite.normal,
      notes: 'Try serving the soup first.',
      dishes: const [
        EventDish(id: 'ed1', dishId: 'd_braised_pork', course: Course.main),
        EventDish(id: 'ed2', dishId: 'd_mapo', course: Course.main),
        EventDish(id: 'ed3', dishId: 'd_bok_choy', course: Course.side),
        EventDish(id: 'ed4', dishId: 'd_tomato_egg', course: Course.soup),
        EventDish(id: 'ed5', dishId: 'd_rice', course: Course.staple),
      ],
    );

    final portions = PortionEngine.calculateEventPortions(
      people: event.guestCount,
      appetite: event.appetite,
      eventDishes: event.dishes,
      dishesById: byId,
    );

    final shopping = ShoppingListEngine.generate(
      sources: [
        for (final p in planEntries)
          ShoppingSource(
            dish: byId[p.dishId]!,
            scaleFactor: p.servings / byId[p.dishId]!.servings,
          ),
        for (final p in portions)
          ShoppingSource(
            dish: byId[p.dishId]!,
            scaleFactor: p.scaleFactor,
          ),
      ],
      ingredientsById: ingredients,
      now: now,
    );

    final pastEvent1 = CookingEvent(
      id: 'ev_past_1',
      name: 'Family Holiday Dinner',
      serveAt: DateTime(now.year, now.month, now.day - 21, 18, 0),
      guestCount: 8,
      appetite: Appetite.hearty,
      notes: 'Cooked braised pork belly the afternoon before.',
      postEventNotes:
          'Braised pork belly was a huge hit! Make 1.5x rice next time.',
      dishes: const [
        EventDish(id: 'pe1', dishId: 'd_braised_pork', course: Course.main),
        EventDish(id: 'pe2', dishId: 'd_mapo', course: Course.main),
        EventDish(id: 'pe3', dishId: 'd_bok_choy', course: Course.side),
        EventDish(id: 'pe4', dishId: 'd_tomato_egg', course: Course.soup),
        EventDish(id: 'pe5', dishId: 'd_rice', course: Course.staple),
      ],
    );

    final pastEvent2 = CookingEvent(
      id: 'ev_past_2',
      name: 'Sunday Friends Lunch',
      serveAt: DateTime(now.year, now.month, now.day - 45, 12, 30),
      guestCount: 5,
      appetite: Appetite.normal,
      postEventNotes: 'Quick menu—everything was ready together in 45 min.',
      dishes: const [
        EventDish(id: 'pe6', dishId: 'd_mapo', course: Course.main),
        EventDish(id: 'pe7', dishId: 'd_bok_choy', course: Course.side),
        EventDish(id: 'pe8', dishId: 'd_rice', course: Course.staple),
      ],
    );

    return AppState(
      settings: const UserSettings(userId: 'local-user'),
      ingredients: ingredients,
      categories: categories,
      dishes: dishes,
      planEntries: planEntries,
      events: [event, pastEvent1, pastEvent2],
      cookLogs: [
        CookLog(
          id: 'cl1',
          dishId: mapo.id,
          cookedAt: now.subtract(const Duration(days: 2)),
          rating: 5,
          notes: 'Just the right spice level!',
        ),
      ],
      shoppingList: shopping,
      managedTags: ({for (final d in dishes) ...d.tags}).toList()..sort(),
    );
  }
}
