const catalogAvailabilityScope = 'ELIGIBLE_PUSHCARTS';

const _maxSafeInteger = 9007199254740991;

final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
  r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

final _utcPattern = RegExp(
  r'^(\d{4}-\d{2}-\d{2})T'
  r'([01]\d|2[0-3]):([0-5]\d):([0-5]\d)'
  r'(?:\.\d{1,6})?Z$',
);

Map<String, dynamic> _requireObject(
  Object? value,
  String field,
) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('$field must be an object');
  }

  return value;
}

String _requireString(
  Map<String, dynamic> json,
  String field,
) {
  final value = json[field];

  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field must be a nonempty string');
  }

  return value;
}

int _requireQuantity(
  Map<String, dynamic> json,
  String field,
) {
  final value = json[field];

  if (value is! int || value < 0 || value > _maxSafeInteger) {
    throw FormatException(
      '$field must be a nonnegative safe integer',
    );
  }

  return value;
}

bool _requireBool(
  Map<String, dynamic> json,
  String field,
) {
  final value = json[field];

  if (value is! bool) {
    throw FormatException('$field must be a boolean');
  }

  return value;
}

String _calendarDate(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}

bool _validCalendarDate(String value) {
  if (!_datePattern.hasMatch(value)) {
    return false;
  }

  final parsed = DateTime.tryParse('${value}T00:00:00Z');

  return parsed != null && _calendarDate(parsed) == value;
}

DateTime _parseSnapshotAt(String value) {
  final match = _utcPattern.firstMatch(value);

  if (match == null || !_validCalendarDate(match.group(1)!)) {
    throw const FormatException(
      'snapshotAt must be a valid UTC ISO timestamp',
    );
  }

  final parsed = DateTime.tryParse(value);

  if (parsed == null || !parsed.isUtc) {
    throw const FormatException('Invalid snapshotAt');
  }

  return parsed;
}

class CatalogProduct {
  const CatalogProduct._({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.price,
    required this.baseUnit,
    required this.isActive,
    required this.availableQuantity,
    required this.isAvailable,
  });

  final String id;
  final String sku;
  final String name;
  final String category;
  final int price;
  final String baseUnit;
  final bool isActive;
  final int availableQuantity;
  final bool isAvailable;

  factory CatalogProduct.fromJson(Object? raw) {
    final json = _requireObject(raw, 'product');

    final id = _requireString(json, 'id').toLowerCase();
    final sku = _requireString(json, 'sku');

    if (!_uuidPattern.hasMatch(id)) {
      throw const FormatException('Invalid product UUID');
    }

    if (sku != sku.trim()) {
      throw const FormatException('Invalid SKU whitespace');
    }

    final isActive = _requireBool(json, 'isActive');

    if (!isActive) {
      throw const FormatException(
        'Inactive product in active catalog',
      );
    }

    final availableQuantity = _requireQuantity(
      json,
      'availableQuantity',
    );

    final isAvailable = _requireBool(json, 'isAvailable');

    if (isAvailable != (availableQuantity > 0)) {
      throw const FormatException(
        'Availability flag does not match quantity',
      );
    }

    return CatalogProduct._(
      id: id,
      sku: sku,
      name: _requireString(json, 'name'),
      category: _requireString(json, 'category'),
      price: _requireQuantity(json, 'price'),
      baseUnit: _requireString(json, 'baseUnit'),
      isActive: isActive,
      availableQuantity: availableQuantity,
      isAvailable: isAvailable,
    );
  }
}

class CatalogSnapshot {
  CatalogSnapshot._({
    required this.snapshotAt,
    required this.businessDate,
    required this.availabilityScope,
    required List<CatalogProduct> items,
    required Map<String, CatalogProduct> byId,
    required Map<String, CatalogProduct> bySku,
  })  : items = List.unmodifiable(items),
        byId = Map.unmodifiable(byId),
        bySku = Map.unmodifiable(bySku);

  final DateTime snapshotAt;
  final String businessDate;
  final String availabilityScope;
  final List<CatalogProduct> items;
  final Map<String, CatalogProduct> byId;
  final Map<String, CatalogProduct> bySku;

  factory CatalogSnapshot.fromJson(Object? raw) {
    final json = _requireObject(raw, 'catalog');

    final snapshotAt = _parseSnapshotAt(
      _requireString(json, 'snapshotAt'),
    );

    final businessDate = _requireString(
      json,
      'businessDate',
    );

    if (!_validCalendarDate(businessDate)) {
      throw const FormatException('Invalid businessDate');
    }

    // Asia/Jakarta uses UTC+07:00 for the current
    // academic application's operational dates.
    final expectedDate = _calendarDate(
      snapshotAt.add(const Duration(hours: 7)),
    );

    if (businessDate != expectedDate) {
      throw const FormatException(
        'businessDate does not match WIB snapshot date',
      );
    }

    final scope = _requireString(
      json,
      'availabilityScope',
    );

    if (scope != catalogAvailabilityScope) {
      throw const FormatException(
        'Unsupported catalog availability scope',
      );
    }

    final rawItems = json['items'];

    if (rawItems is! List) {
      throw const FormatException('items must be a list');
    }

    final items = <CatalogProduct>[];
    final byId = <String, CatalogProduct>{};
    final bySku = <String, CatalogProduct>{};

    for (final rawItem in rawItems) {
      final product = CatalogProduct.fromJson(rawItem);

      if (byId.containsKey(product.id)) {
        throw const FormatException(
          'Duplicate or conflicting product UUID',
        );
      }

      if (bySku.containsKey(product.sku)) {
        throw const FormatException(
          'Duplicate or conflicting product SKU',
        );
      }

      items.add(product);
      byId[product.id] = product;
      bySku[product.sku] = product;
    }

    return CatalogSnapshot._(
      snapshotAt: snapshotAt,
      businessDate: businessDate,
      availabilityScope: scope,
      items: items,
      byId: byId,
      bySku: bySku,
    );
  }

  CatalogProduct? resolveProduct({
    required String id,
    required String sku,
  }) {
    final product = byId[id.toLowerCase()];

    if (product == null || product.sku != sku) {
      return null;
    }

    return product;
  }
}
