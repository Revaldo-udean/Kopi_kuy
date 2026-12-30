class TomorrowResponse {
  TomorrowResponse({
    required this.rows,
    required this.warehouseStock,
  });

  final List<TomorrowRequestRow> rows;
  final Map<String, int> warehouseStock;
}

class TomorrowRequestRow {
  TomorrowRequestRow({
    required this.id,
    required this.status,
    required this.items,
    required this.pushcartCode,
    required this.riderName,
    required this.createdAt,
    required this.note,
  });

  final String id;
  final String status;
  final Map<String, int> items;
  final String pushcartCode;
  final String riderName;
  final String? createdAt;
  final String note;
}

int _strictNonNegativeInt(Object? value) {
  if (value is! int || value < 0) {
    throw const FormatException('Jumlah stok gudang tidak valid');
  }
  return value;
}

int _strictPositiveInt(Object? value) {
  if (value is! int || value <= 0) {
    throw const FormatException('Jumlah pesanan tidak valid');
  }
  return value;
}

TomorrowResponse parseTomorrowResponse(Map<String, dynamic> response) {
  final rawWarehouse = response['warehouseStock'];
  final rawRows = response['data'];

  if (rawWarehouse is! Map || rawRows is! List) {
    throw const FormatException('Respons stok besok tidak lengkap');
  }

  final warehouse = <String, int>{};
  for (final entry in rawWarehouse.entries) {
    if (entry.key is! String || (entry.key as String).trim().isEmpty) {
      throw const FormatException('Nama produk gudang tidak valid');
    }
    warehouse[entry.key as String] = _strictNonNegativeInt(entry.value);
  }

  final rows = <TomorrowRequestRow>[];
  for (final rawRow in rawRows) {
    if (rawRow is! Map) {
      throw const FormatException('Baris pesanan tidak valid');
    }

    if (rawRow['kind'] != 'TOMORROW') continue;

    final id = rawRow['id'];
    final status = rawRow['status'];
    final rawItems = rawRow['items'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('ID pesanan tidak valid');
    }

    if (status is! String ||
        !const {
          'PENDING',
          'APPROVED',
          'DISPATCHED',
          'REJECTED',
          'COMPLETED',
        }.contains(status)) {
      throw const FormatException('Status pesanan tidak dikenal');
    }

    if (rawItems is! List || rawItems.isEmpty) {
      throw const FormatException('Item pesanan tidak valid');
    }

    final items = <String, int>{};

    for (final rawItem in rawItems) {
      if (rawItem is! Map) {
        throw const FormatException('Baris item tidak valid');
      }

      final name = rawItem['productName'];
      if (name is! String || name.trim().isEmpty) {
        throw const FormatException('Nama produk tidak valid');
      }

      final qty = _strictPositiveInt(rawItem['quantity']);
      final current = items[name] ?? 0;
      items[name] = current + qty;
    }

    rows.add(
      TomorrowRequestRow(
        id: id,
        status: status,
        items: items,
        pushcartCode: (rawRow['pushcartCode'] ?? 'CART').toString(),
        riderName: (rawRow['riderName'] ?? 'Rider').toString(),
        createdAt: rawRow['createdAt']?.toString(),
        note: (rawRow['note'] ?? '').toString(),
      ),
    );
  }

  return TomorrowResponse(rows: rows, warehouseStock: warehouse);
}
