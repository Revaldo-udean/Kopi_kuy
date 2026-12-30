import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/tomorrow_response_parser.dart';

void main() {
  Map<String, dynamic> payload({
    Object? stock = 10,
    Object? quantity = 3,
    Object? status = 'PENDING',
  }) {
    return {
      'warehouseStock': {'Kopi Susu': stock},
      'data': [
        {
          'id': 'request-1',
          'kind': 'TOMORROW',
          'status': status,
          'items': [
            {'productName': 'Kopi Susu', 'quantity': quantity},
          ],
        },
      ],
    };
  }

  test('accepts valid warehouse stock and request', () {
    final result = parseTomorrowResponse(payload());
    expect(result.warehouseStock['Kopi Susu'], 10);
    expect(result.rows.single.items['Kopi Susu'], 3);
  });

  test('accepts legitimate zero warehouse stock', () {
    final result = parseTomorrowResponse(payload(stock: 0));
    expect(result.warehouseStock['Kopi Susu'], 0);
  });

  test('rejects malformed warehouse stock', () {
    expect(
      () => parseTomorrowResponse(payload(stock: 'invalid')),
      throwsFormatException,
    );
  });

  test('rejects negative warehouse stock', () {
    expect(
      () => parseTomorrowResponse(payload(stock: -1)),
      throwsFormatException,
    );
  });

  test('rejects malformed request quantity', () {
    expect(
      () => parseTomorrowResponse(payload(quantity: 'invalid')),
      throwsFormatException,
    );
  });

  test('rejects unknown status', () {
    expect(
      () => parseTomorrowResponse(payload(status: 'UNKNOWN')),
      throwsFormatException,
    );
  });

  test('rejects missing warehouse snapshot', () {
    final data = payload()..remove('warehouseStock');
    expect(() => parseTomorrowResponse(data), throwsFormatException);
  });

  test('rejects empty item list', () {
    final data = payload();
    (data['data'] as List).first['items'] = [];
    expect(() => parseTomorrowResponse(data), throwsFormatException);
  });
}
