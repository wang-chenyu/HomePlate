import 'package:uuid/uuid.dart';

import '../models/enums.dart';
import '../models/models.dart';
import 'unit_engine.dart';

/// A dish + scale factor input for generating a shopping list.
class ShoppingSource {
  const ShoppingSource({
    required this.dish,
    required this.scaleFactor,
  });

  final Dish dish;
  final double scaleFactor;
}

/// Builds a merged shopping list from meal plans and/or events (PRD section 6.7).
class ShoppingListEngine {
  const ShoppingListEngine._();

  static const _uuid = Uuid();

  /// Generates a shopping list from [sources].
  ///
  /// - Merges identical `ingredientId` lines.
  /// - Sums compatible units (via [UnitEngine.combine]); keeps incompatible units side by side.
  /// - Preserves manual items and checked state from [previousItems] where possible.
  static ShoppingList generate({
    required List<ShoppingSource> sources,
    required Map<String, Ingredient> ingredientsById,
    List<ShoppingItem> previousItems = const [],
    DateTime? rangeStart,
    DateTime? rangeEnd,
    DateTime? now,
  }) {
    final buckets = <String, _MergeBucket>{};

    for (final source in sources) {
      final dish = source.dish;
      final scale = source.scaleFactor > 0 ? source.scaleFactor : 1.0;

      for (final line in dish.ingredients) {
        final key = line.ingredientId.isNotEmpty
            ? line.ingredientId
            : 'name:${line.name.trim().toLowerCase()}';
        final lib = ingredientsById[line.ingredientId];
        final bucket = buckets.putIfAbsent(
          key,
          () => _MergeBucket(
            ingredientId: line.ingredientId.isEmpty ? null : line.ingredientId,
            displayName: lib?.name ?? line.name,
            aisle: lib?.aisle ?? Aisle.other,
            isPantryStaple: lib?.isPantryStaple ?? false,
          ),
        );

        bucket.sourceDishNames.add(dish.name);

        if (line.quantity == null) {
          bucket.toTaste = true;
        } else {
          final scaled = line.quantity! * scale;
          bucket.addAmount(scaled, line.unit);
        }
      }
    }

    // Track previous checked state by ingredientId / displayName.
    final prevChecked = <String, bool>{
      for (final item in previousItems)
        if (!item.isManual)
          (item.ingredientId ?? 'name:${item.displayName.toLowerCase()}'):
              item.isChecked,
    };

    final items = <ShoppingItem>[];

    for (final entry in buckets.entries) {
      final b = entry.value;
      final roundedAmounts = b.amounts
          .map(
            (a) => ShoppingItemAmount(
              quantity: UnitEngine.roundForCooking(a.quantity, a.unit),
              unit: UnitEngine.normalizeUnit(a.unit),
            ),
          )
          .toList();

      items.add(
        ShoppingItem(
          id: _uuid.v4(),
          displayName: b.displayName,
          ingredientId: b.ingredientId,
          aisle: b.aisle,
          isPantryStaple: b.isPantryStaple,
          amounts: roundedAmounts,
          toTaste: b.toTaste,
          sourceDishNames: b.sourceDishNames.toList()..sort(),
          isChecked: prevChecked[entry.key] ?? false,
        ),
      );
    }

    // Keep manual items from the previous list.
    for (final manual in previousItems.where((i) => i.isManual)) {
      items.add(manual);
    }

    // Sort by aisle order, then pantry staple last, then name.
    items.sort((a, b) {
      if (a.isPantryStaple != b.isPantryStaple) {
        return a.isPantryStaple ? 1 : -1;
      }
      final aisleCmp = a.aisle.index.compareTo(b.aisle.index);
      if (aisleCmp != 0) return aisleCmp;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });

    return ShoppingList(
      id: _uuid.v4(),
      createdAt: now ?? DateTime.now(),
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      items: items,
    );
  }

  /// Groups non-staple items by aisle and separates pantry staples.
  static ({Map<Aisle, List<ShoppingItem>> byAisle, List<ShoppingItem> staples})
  groupByAisle(ShoppingList list) {
    final byAisle = <Aisle, List<ShoppingItem>>{};
    final staples = <ShoppingItem>[];

    for (final item in list.items) {
      if (item.isPantryStaple) {
        staples.add(item);
      } else {
        byAisle.putIfAbsent(item.aisle, () => []).add(item);
      }
    }
    return (byAisle: byAisle, staples: staples);
  }

  /// Formats a shopping list as plain text for sharing / export.
  static String formatAsPlainText(ShoppingList list) {
    final grouped = groupByAisle(list);
    final buf = StringBuffer('Home Plate Shopping List\n');

    for (final aisle in Aisle.values) {
      final items = grouped.byAisle[aisle];
      if (items == null || items.isEmpty) continue;
      buf.writeln('\n${aisle.label}');
      for (final item in items) {
        final check = item.isChecked ? '[x]' : '[ ]';
        final qty = formatAmounts(item);
        buf.writeln(
          qty.isEmpty
              ? '$check ${item.displayName}'
              : '$check ${item.displayName} — $qty',
        );
      }
    }

    if (grouped.staples.isNotEmpty) {
      buf.writeln('\nYou probably have these:');
      for (final item in grouped.staples) {
        final check = item.isChecked ? '[x]' : '[ ]';
        buf.writeln('$check ${item.displayName}');
      }
    }

    return buf.toString().trimRight();
  }

  /// Formats an item's amount(s), e.g., `2 pcs + 100 g`.
  static String formatAmounts(ShoppingItem item) {
    final parts = <String>[];
    for (final a in item.amounts) {
      final numStr = UnitEngine.formatQuantity(a.quantity, unit: a.unit);
      if (a.unit != null && a.unit!.isNotEmpty) {
        parts.add('$numStr ${a.unit}');
      } else {
        parts.add(numStr);
      }
    }
    if (item.toTaste && parts.isEmpty) return 'to taste';
    if (item.toTaste) parts.add('to taste');
    return parts.join(' + ');
  }
}

class _MergeBucket {
  _MergeBucket({
    required this.ingredientId,
    required this.displayName,
    required this.aisle,
    required this.isPantryStaple,
  });

  final String? ingredientId;
  final String displayName;
  final Aisle aisle;
  final bool isPantryStaple;
  final List<ShoppingItemAmount> amounts = [];
  final Set<String> sourceDishNames = {};
  bool toTaste = false;

  void addAmount(double quantity, String? unit) {
    for (var i = 0; i < amounts.length; i++) {
      final existing = amounts[i];
      final combined = UnitEngine.combine(
        existing.quantity,
        existing.unit,
        quantity,
        unit,
      );
      if (combined != null) {
        amounts[i] = ShoppingItemAmount(
          quantity: combined.quantity,
          unit: combined.unit,
        );
        return;
      }
    }
    amounts.add(
      ShoppingItemAmount(
        quantity: quantity,
        unit: UnitEngine.normalizeUnit(unit),
      ),
    );
  }
}
