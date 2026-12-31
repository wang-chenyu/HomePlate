import 'package:fraction/fraction.dart';
import 'package:units_converter/units_converter.dart';

/// Broad dimension of a cooking unit.
enum UnitDimension { mass, volume, count, custom }

/// Describes a normalized unit supported by Home Plate.
class UnitDef {
  const UnitDef({
    required this.code,
    required this.aliases,
    required this.dimension,
    this.massUnit,
    this.volumeUnit,
  });

  final String code;
  final List<String> aliases;
  final UnitDimension dimension;
  final MASS? massUnit;
  final VOLUME? volumeUnit;
}

/// Handles unit normalization, conversion (via `units_converter`),
/// fraction parsing/formatting (via `fraction`), and cooking-friendly rounding.
class UnitEngine {
  const UnitEngine._();

  static const List<UnitDef> _registry = [
    // Mass (metric & US)
    UnitDef(
      code: 'g',
      aliases: ['g', 'gram', 'grams', '克'],
      dimension: UnitDimension.mass,
      massUnit: MASS.grams,
    ),
    UnitDef(
      code: 'kg',
      aliases: ['kg', 'kilogram', 'kilograms', '千克', '公斤'],
      dimension: UnitDimension.mass,
      massUnit: MASS.kilograms,
    ),
    UnitDef(
      code: 'oz',
      aliases: ['oz', 'ounce', 'ounces'],
      dimension: UnitDimension.mass,
      massUnit: MASS.ounces,
    ),
    UnitDef(
      code: 'lb',
      aliases: ['lb', 'lbs', 'pound', 'pounds'],
      dimension: UnitDimension.mass,
      massUnit: MASS.pounds,
    ),
    // Volume (metric & US)
    UnitDef(
      code: 'ml',
      aliases: ['ml', 'milliliter', 'milliliters', '毫升'],
      dimension: UnitDimension.volume,
      volumeUnit: VOLUME.milliliters,
    ),
    UnitDef(
      code: 'L',
      aliases: ['l', 'liter', 'liters', '升'],
      dimension: UnitDimension.volume,
      volumeUnit: VOLUME.liters,
    ),
    UnitDef(
      code: 'tsp',
      aliases: ['tsp', 'teaspoon', 'teaspoons'],
      dimension: UnitDimension.volume,
      volumeUnit: VOLUME.teaspoonsUs,
    ),
    UnitDef(
      code: 'tbsp',
      aliases: ['tbsp', 'tablespoon', 'tablespoons'],
      dimension: UnitDimension.volume,
      volumeUnit: VOLUME.tablespoonsUs,
    ),
    UnitDef(
      code: 'cup',
      aliases: ['cup', 'cups'],
      dimension: UnitDimension.volume,
      volumeUnit: VOLUME.usCups,
    ),
    UnitDef(
      code: 'fl oz',
      aliases: ['fl oz', 'floz', 'fluid ounce', 'fluid ounces'],
      dimension: UnitDimension.volume,
      volumeUnit: VOLUME.usFluidOunces,
    ),
    // Count units
    UnitDef(
      code: 'pcs',
      aliases: ['pc', 'pcs', 'piece', 'pieces', '个', '颗'],
      dimension: UnitDimension.count,
    ),
    UnitDef(
      code: 'clove',
      aliases: ['clove', 'cloves', '瓣'],
      dimension: UnitDimension.count,
    ),
    UnitDef(
      code: 'bunch',
      aliases: ['bunch', 'bunches', '把', '束'],
      dimension: UnitDimension.count,
    ),
    UnitDef(
      code: 'can',
      aliases: ['can', 'cans', '罐'],
      dimension: UnitDimension.count,
    ),
  ];

  static final Map<String, UnitDef> _byAlias = {
    for (final def in _registry)
      for (final alias in def.aliases) alias.toLowerCase(): def,
  };

  /// Returns all built-in unit codes for autocomplete/pickers.
  static List<String> get builtInUnitCodes =>
      _registry.map((u) => u.code).toList(growable: false);

  /// Looks up a built-in unit by code or alias (case-insensitive).
  static UnitDef? lookup(String? rawUnit) {
    if (rawUnit == null) return null;
    final key = rawUnit.trim().toLowerCase();
    if (key.isEmpty) return null;
    return _byAlias[key];
  }

  /// Normalizes a raw unit string to its canonical code when known.
  /// Preserves user-defined units (e.g., `勺`, `片`) trimmed as entered.
  static String? normalizeUnit(String? rawUnit) {
    if (rawUnit == null) return null;
    final trimmed = rawUnit.trim();
    if (trimmed.isEmpty) return null;
    return lookup(trimmed)?.code ?? trimmed;
  }

  /// Returns true when two units can be converted and summed together.
  static bool canCombine(String? rawA, String? rawB) {
    final normA = normalizeUnit(rawA);
    final normB = normalizeUnit(rawB);
    if (normA == null && normB == null) return true;
    if (normA == null || normB == null) return false;
    if (normA == normB) return true;

    final defA = lookup(normA);
    final defB = lookup(normB);
    if (defA == null || defB == null) return false;
    return (defA.dimension == UnitDimension.mass &&
            defB.dimension == UnitDimension.mass) ||
        (defA.dimension == UnitDimension.volume &&
            defB.dimension == UnitDimension.volume);
  }

  /// Converts [value] from [fromUnit] to [toUnit].
  /// Returns null if units are incompatible.
  static double? convert(double value, String? fromUnit, String? toUnit) {
    final normFrom = normalizeUnit(fromUnit);
    final normTo = normalizeUnit(toUnit);
    if (normFrom == normTo) return value;

    final defFrom = lookup(normFrom);
    final defTo = lookup(normTo);
    if (defFrom == null || defTo == null) return null;

    if (defFrom.dimension == UnitDimension.mass &&
        defTo.dimension == UnitDimension.mass) {
      return value.convertFromTo(defFrom.massUnit!, defTo.massUnit!);
    }
    if (defFrom.dimension == UnitDimension.volume &&
        defTo.dimension == UnitDimension.volume) {
      return value.convertFromTo(defFrom.volumeUnit!, defTo.volumeUnit!);
    }
    return null;
  }

  /// Adds two compatible amounts and returns a friendly unit + quantity.
  ///
  /// Examples:
  /// - `200 g + 0.5 kg` -> `(700, 'g')` (or `(1.2, 'kg')` when >= 1000 g)
  /// - `1 tbsp + 2 tsp` -> `(5, 'tsp')`
  static ({double quantity, String? unit})? combine(
    double qtyA,
    String? rawUnitA,
    double qtyB,
    String? rawUnitB,
  ) {
    final normA = normalizeUnit(rawUnitA);
    final normB = normalizeUnit(rawUnitB);

    if (normA == normB) {
      final sum = qtyA + qtyB;
      return _simplify(sum, normA);
    }

    final defA = lookup(normA);
    final defB = lookup(normB);
    if (defA == null || defB == null) return null;

    if (defA.dimension == UnitDimension.mass &&
        defB.dimension == UnitDimension.mass) {
      final gramsA = qtyA.convertFromTo(defA.massUnit!, MASS.grams)!;
      final gramsB = qtyB.convertFromTo(defB.massUnit!, MASS.grams)!;
      return _simplify(gramsA + gramsB, 'g');
    }

    if (defA.dimension == UnitDimension.volume &&
        defB.dimension == UnitDimension.volume) {
      // Combine in the smaller of the two units (or ml if mixing metric & US)
      final aIsUs =
          defA.code == 'tsp' ||
          defA.code == 'tbsp' ||
          defA.code == 'cup' ||
          defA.code == 'fl oz';
      final bIsUs =
          defB.code == 'tsp' ||
          defB.code == 'tbsp' ||
          defB.code == 'cup' ||
          defB.code == 'fl oz';

      if (aIsUs && bIsUs) {
        final tspA = qtyA.convertFromTo(defA.volumeUnit!, VOLUME.teaspoonsUs)!;
        final tspB = qtyB.convertFromTo(defB.volumeUnit!, VOLUME.teaspoonsUs)!;
        return _simplify(tspA + tspB, 'tsp');
      }

      final mlA = qtyA.convertFromTo(defA.volumeUnit!, VOLUME.milliliters)!;
      final mlB = qtyB.convertFromTo(defB.volumeUnit!, VOLUME.milliliters)!;
      return _simplify(mlA + mlB, 'ml');
    }

    return null;
  }

  static ({double quantity, String? unit}) _simplify(double qty, String? unit) {
    if (unit == 'g' && qty >= 1000) {
      return (quantity: _cleanDouble(qty / 1000), unit: 'kg');
    }
    if (unit == 'ml' && qty >= 1000) {
      return (quantity: _cleanDouble(qty / 1000), unit: 'L');
    }
    if (unit == 'tsp' && qty >= 6 && (qty % 3).abs() < 0.01) {
      return (quantity: _cleanDouble(qty / 3), unit: 'tbsp');
    }
    return (quantity: _cleanDouble(qty), unit: unit);
  }

  /// Rounds a scaled cooking quantity to a sensible, human-friendly value.
  static double roundForCooking(double value, String? rawUnit) {
    if (value <= 0) return 0;
    final norm = normalizeUnit(rawUnit);
    final def = lookup(norm);

    // Count items round up to whole numbers (e.g., 1.2 eggs -> 2).
    if (def?.dimension == UnitDimension.count) {
      return value.ceilToDouble();
    }

    // Metric grams/ml: nearest 5 when >= 20, else nearest 1.
    if (norm == 'g' || norm == 'ml') {
      if (value >= 20) return (value / 5).round() * 5.0;
      return value.roundToDouble().clamp(1, double.infinity);
    }

    // Spoons and cups: nearest quarter (0.25).
    if (norm == 'tsp' || norm == 'tbsp' || norm == 'cup') {
      return (value * 4).round() / 4.0;
    }

    // kg, L, oz, lb, custom: 2 decimal places max.
    return _cleanDouble(value);
  }

  /// Parses decimal, fraction, mixed fraction, or unicode fraction strings.
  /// Examples: `"1.5"`, `"1/2"`, `"1 1/2"`, `"½"`.
  static double? parseQuantity(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final direct = double.tryParse(trimmed);
    if (direct != null) return direct;

    // Replace common Unicode fractions.
    final normalized = trimmed
        .replaceAll('¼', ' 1/4')
        .replaceAll('½', ' 1/2')
        .replaceAll('¾', ' 3/4')
        .replaceAll('⅓', ' 1/3')
        .replaceAll('⅔', ' 2/3')
        .replaceAll('⅛', ' 1/8')
        .trim();

    if (normalized.contains(' ')) {
      try {
        return MixedFraction.fromString(normalized).toDouble();
      } catch (_) {
        return null;
      }
    }

    if (normalized.contains('/')) {
      try {
        return Fraction.fromString(normalized).toDouble();
      } catch (_) {
        return null;
      }
    }

    return double.tryParse(normalized);
  }

  /// Formats a quantity cleanly for display (using glyphs for common fractions).
  static String formatQuantity(double value, {String? unit}) {
    final norm = normalizeUnit(unit);
    final useFractions = norm == 'cup' || norm == 'tsp' || norm == 'tbsp';

    if (useFractions && (value - value.round()).abs() > 0.01) {
      final rounded = (value * 8).round() / 8.0;
      final mf = MixedFraction.fromDouble(rounded, precision: 1e-3);
      return mf.toStringAsGlyph();
    }

    if ((value - value.round()).abs() < 0.001) {
      return value.round().toString();
    }
    final s = value.toStringAsFixed(2);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static double _cleanDouble(double v) => double.parse(v.toStringAsFixed(2));
}
