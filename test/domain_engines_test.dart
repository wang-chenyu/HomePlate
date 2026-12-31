import 'package:flutter_test/flutter_test.dart';
import 'package:home_plate/src/domain/portion_engine.dart';
import 'package:home_plate/src/domain/search_index.dart';
import 'package:home_plate/src/domain/shopping_list_engine.dart';
import 'package:home_plate/src/domain/unit_engine.dart';
import 'package:home_plate/src/models/enums.dart';
import 'package:home_plate/src/models/models.dart';

void main() {
  final now = DateTime(2026, 12, 29);

  group('UnitEngine', () {
    test('normalizes known aliases and preserves custom units', () {
      expect(UnitEngine.normalizeUnit('grams'), 'g');
      expect(UnitEngine.normalizeUnit('克'), 'g');
      expect(UnitEngine.normalizeUnit('TBSP'), 'tbsp');
      expect(UnitEngine.normalizeUnit('瓣'), 'clove');
      expect(UnitEngine.normalizeUnit(' 勺 '), '勺');
    });

    test('combines compatible mass units (200 g + 0.5 kg = 700 g)', () {
      final result = UnitEngine.combine(200, 'g', 0.5, 'kg');
      expect(result, isNotNull);
      expect(result!.quantity, closeTo(700, 0.01));
      expect(result.unit, 'g');
    });

    test('promotes large mass sums to kg', () {
      final result = UnitEngine.combine(800, 'g', 0.5, 'kg');
      expect(result!.quantity, closeTo(1.3, 0.01));
      expect(result.unit, 'kg');
    });

    test('combines compatible US volume units (1 tbsp + 2 tsp = 5 tsp)', () {
      final result = UnitEngine.combine(1, 'tbsp', 2, 'tsp');
      expect(result, isNotNull);
      expect(result!.quantity, closeTo(5, 0.01));
      expect(result.unit, 'tsp');
    });

    test('returns null for incompatible units (pcs vs g)', () {
      expect(UnitEngine.combine(2, 'pcs', 100, 'g'), isNull);
    });

    test('parses decimals, fractions, mixed fractions, and glyphs', () {
      expect(UnitEngine.parseQuantity('1.5'), 1.5);
      expect(UnitEngine.parseQuantity('1/2'), 0.5);
      expect(UnitEngine.parseQuantity('1 1/2'), 1.5);
      expect(UnitEngine.parseQuantity('½'), 0.5);
      expect(UnitEngine.parseQuantity('2¾'), closeTo(2.75, 0.001));
    });

    test('rounds scaled values sensibly for cooking', () {
      expect(UnitEngine.roundForCooking(1.2, 'pcs'), 2);
      expect(UnitEngine.roundForCooking(142, 'g'), 140);
      expect(UnitEngine.roundForCooking(143, 'g'), 145);
      expect(UnitEngine.roundForCooking(1.18, 'tbsp'), 1.25);
    });
  });

  group('PortionEngine', () {
    Dish makeDish(String id, int servings, Course course) => Dish(
      id: id,
      name: id,
      servings: servings,
      defaultCourse: course,
      createdAt: now,
      updatedAt: now,
    );

    test('matches PRD 10-person event example', () {
      final dishes = {
        'm1': makeDish('m1', 4, Course.main),
        'm2': makeDish('m2', 4, Course.main),
        'm3': makeDish('m3', 4, Course.main),
        's1': makeDish('s1', 4, Course.side),
        's2': makeDish('s2', 4, Course.side),
        'soup': makeDish('soup', 4, Course.soup),
        'rice': makeDish('rice', 4, Course.staple),
      };
      final eventDishes = [
        const EventDish(id: 'e1', dishId: 'm1', course: Course.main),
        const EventDish(id: 'e2', dishId: 'm2', course: Course.main),
        const EventDish(id: 'e3', dishId: 'm3', course: Course.main),
        const EventDish(id: 'e4', dishId: 's1', course: Course.side),
        const EventDish(id: 'e5', dishId: 's2', course: Course.side),
        const EventDish(id: 'e6', dishId: 'soup', course: Course.soup),
        const EventDish(id: 'e7', dishId: 'rice', course: Course.staple),
      ];

      final portions = PortionEngine.calculateEventPortions(
        people: 10,
        appetite: Appetite.normal,
        eventDishes: eventDishes,
        dishesById: dishes,
      );

      final byId = {for (final p in portions) p.eventDishId: p};
      // Budget = 10 * (1 + 0.15 * 5) = 17.5; totalWeight = 4.8 (3*1 + 2*0.6 + 0.6)
      // Wait: PRD says 4.2? Let's verify: 3 mains (3.0) + 2 sides (1.2) + 1 soup (0.6) = 4.8
      expect(
        PortionEngine.sharedBudget(
          people: 10,
          appetite: Appetite.normal,
          sharedDishCount: 6,
        ),
        closeTo(17.5, 0.001),
      );
      expect(byId['e1']!.effectiveServings, closeTo(17.5 * 1.0 / 4.8, 0.01));
      expect(byId['e4']!.effectiveServings, closeTo(17.5 * 0.6 / 4.8, 0.01));
      expect(byId['e7']!.effectiveServings, 10.0);
    });

    test('matches household of 3 everyday example', () {
      final dishes = {
        'm1': makeDish('m1', 2, Course.main),
        'm2': makeDish('m2', 2, Course.main),
        's1': makeDish('s1', 2, Course.side),
        'rice': makeDish('rice', 2, Course.staple),
      };
      final eventDishes = [
        const EventDish(id: 'e1', dishId: 'm1', course: Course.main),
        const EventDish(id: 'e2', dishId: 'm2', course: Course.main),
        const EventDish(id: 'e3', dishId: 's1', course: Course.side),
        const EventDish(id: 'e4', dishId: 'rice', course: Course.staple),
      ];

      final portions = PortionEngine.calculateEventPortions(
        people: 3,
        appetite: Appetite.normal,
        eventDishes: eventDishes,
        dishesById: dishes,
      );
      final byId = {for (final p in portions) p.eventDishId: p};
      // Budget = 3 * 1.3 = 3.9; totalWeight = 2.6 -> main = 1.5, side = 0.9
      expect(byId['e1']!.effectiveServings, closeTo(1.5, 0.001));
      expect(byId['e3']!.effectiveServings, closeTo(0.9, 0.001));
      expect(byId['e1']!.scaleFactor, closeTo(0.75, 0.001));
      expect(byId['e4']!.effectiveServings, 3.0);
    });

    test('respects locked override while other dishes recalculate', () {
      final dishes = {
        'm1': makeDish('m1', 2, Course.main),
        'm2': makeDish('m2', 2, Course.main),
      };
      final eventDishes = [
        const EventDish(
          id: 'e1',
          dishId: 'm1',
          course: Course.main,
          servingsOverride: 6,
          isLocked: true,
        ),
        const EventDish(id: 'e2', dishId: 'm2', course: Course.main),
      ];

      final portions = PortionEngine.calculateEventPortions(
        people: 4,
        appetite: Appetite.normal,
        eventDishes: eventDishes,
        dishesById: dishes,
      );
      final byId = {for (final p in portions) p.eventDishId: p};
      expect(byId['e1']!.effectiveServings, 6);
      expect(byId['e1']!.isLocked, isTrue);
      expect(byId['e2']!.effectiveServings, closeTo(2.3, 0.01));
    });

    test('caps shared budget at 2x people', () {
      expect(
        PortionEngine.sharedBudget(
          people: 10,
          appetite: Appetite.hearty,
          sharedDishCount: 10,
        ),
        20.0,
      );
    });
  });

  group('ShoppingListEngine', () {
    test('merges compatible units, separates incompatible & staples, keeps manual items', () {
      final lib = {
        'onion': const Ingredient(
          id: 'onion',
          name: 'Onion',
          aisle: Aisle.produce,
        ),
        'pork': const Ingredient(
          id: 'pork',
          name: 'Pork belly',
          aisle: Aisle.meatAndSeafood,
        ),
        'salt': const Ingredient(
          id: 'salt',
          name: 'Salt',
          aisle: Aisle.spices,
          isPantryStaple: true,
        ),
      };

      final dishA = Dish(
        id: 'd1',
        name: 'Braised Pork',
        createdAt: now,
        updatedAt: now,
        ingredients: const [
          DishIngredient(
            id: 'i1',
            ingredientId: 'pork',
            name: 'Pork belly',
            quantity: 200,
            unit: 'g',
          ),
          DishIngredient(
            id: 'i2',
            ingredientId: 'onion',
            name: 'Onion',
            quantity: 2,
            unit: 'pcs',
          ),
          DishIngredient(
            id: 'i3',
            ingredientId: 'salt',
            name: 'Salt',
          ),
        ],
      );

      final dishB = Dish(
        id: 'd2',
        name: 'Pork Soup',
        createdAt: now,
        updatedAt: now,
        ingredients: const [
          DishIngredient(
            id: 'i4',
            ingredientId: 'pork',
            name: 'Pork belly',
            quantity: 0.5,
            unit: 'kg',
          ),
          DishIngredient(
            id: 'i5',
            ingredientId: 'onion',
            name: 'Onion',
            quantity: 100,
            unit: 'g',
          ),
        ],
      );

      const previous = [
        ShoppingItem(
          id: 'm1',
          displayName: 'Paper towels',
          aisle: Aisle.other,
          isManual: true,
        ),
        ShoppingItem(
          id: 'prev_pork',
          displayName: 'Pork belly',
          ingredientId: 'pork',
          isChecked: true,
        ),
      ];

      final list = ShoppingListEngine.generate(
        sources: [
          ShoppingSource(dish: dishA, scaleFactor: 1.0),
          ShoppingSource(dish: dishB, scaleFactor: 1.0),
        ],
        ingredientsById: lib,
        previousItems: previous,
        now: now,
      );

      final grouped = ShoppingListEngine.groupByAisle(list);
      expect(grouped.staples.map((i) => i.displayName), ['Salt']);

      final pork = list.items.firstWhere((i) => i.ingredientId == 'pork');
      expect(ShoppingListEngine.formatAmounts(pork), '700 g');
      expect(pork.isChecked, isTrue);
      expect(pork.sourceDishNames, ['Braised Pork', 'Pork Soup']);

      final onion = list.items.firstWhere((i) => i.ingredientId == 'onion');
      expect(ShoppingListEngine.formatAmounts(onion), '2 pcs + 100 g');

      expect(list.items.any((i) => i.isManual && i.displayName == 'Paper towels'), isTrue);

      final text = ShoppingListEngine.formatAsPlainText(list);
      expect(text, contains('Pork belly — 700 g'));
      expect(text, contains('You probably have these:'));
    });
  });

  group('SearchIndex', () {
    test('supports Chinese substring search without spaces', () {
      final mapo = Dish(
        id: '1',
        name: '麻婆豆腐',
        tags: const ['spicy'],
        ingredients: const [
          DishIngredient(id: 'i1', ingredientId: 'tofu', name: '嫩豆腐'),
        ],
        createdAt: now,
        updatedAt: now,
      );
      final noodles = Dish(
        id: '2',
        name: 'Beef Noodles',
        tags: const ['quick'],
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now,
      );

      final res = SearchIndex.search(
        [mapo, noodles],
        const DishFilter(query: '豆腐'),
      );
      expect(res.map((d) => d.id), ['1']);

      final byTag = SearchIndex.search(
        [mapo, noodles],
        const DishFilter(tags: {'quick'}),
      );
      expect(byTag.map((d) => d.id), ['2']);
    });
  });

  group('UserSettings', () {
    test('defaults household size to 3 and clamps to 1..20', () {
      const s = UserSettings(userId: 'u1');
      expect(s.householdSize, 3);
      expect(s.copyWith(householdSize: 0).householdSize, 1);
      expect(s.copyWith(householdSize: 50).householdSize, 20);

      final roundTrip = UserSettings.fromMap(s.copyWith(householdSize: 5).toMap());
      expect(roundTrip.householdSize, 5);
    });
  });
}
