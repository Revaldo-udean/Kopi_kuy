import '../core/services/api_client.dart';
import '../models/catalog_snapshot.dart';
import '../models/catalog_state.dart';

class EligiblePushcart {
  const EligiblePushcart({
    required this.id,
    required this.code,
  });

  final String id;
  final String code;
}

class CatalogEligibilitySnapshot {
  CatalogEligibilitySnapshot({
    required this.snapshotAt,
    required List<EligiblePushcart> pushcarts,
  }) : pushcarts = List.unmodifiable(pushcarts);

  final DateTime snapshotAt;
  final List<EligiblePushcart> pushcarts;
}

class CatalogService {
  CatalogService(this._api);

  final ApiClient _api;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<Map<String, dynamic>> fetchRawCatalog() {
    return _api.get('/menu');
  }

  Future<CatalogSnapshot> fetchCatalog() async {
    return CatalogSnapshot.fromJson(await fetchRawCatalog());
  }

  Future<CatalogEligibilitySnapshot> fetchEligiblePushcarts(
    Map<String, int> demand,
  ) async {
    if (demand.isEmpty || demand.length > 100) {
      throw ArgumentError('Invalid catalog demand');
    }

    final items = <Map<String, dynamic>>[];

    for (final entry in demand.entries) {
      if (entry.key.isEmpty ||
          entry.key.length > 64 ||
          entry.key != entry.key.trim() ||
          entry.value <= 0 ||
          entry.value > 9007199254740991) {
        throw ArgumentError('Invalid catalog item');
      }

      items.add({
        'sku': entry.key,
        'qty': entry.value,
      });
    }

    final response = await _api.post(
      '/menu/eligible-pushcarts',
      body: {'items': items},
    );

    final rawTimestamp = response['snapshotAt'];

    if (rawTimestamp is! String || !rawTimestamp.endsWith('Z')) {
      throw const FormatException('Invalid eligibility timestamp');
    }

    final timestamp = DateTime.tryParse(rawTimestamp);

    if (timestamp == null || !timestamp.isUtc) {
      throw const FormatException('Invalid eligibility timestamp');
    }

    // Reuse the existing CAT-V1 timestamp validation.
    final wib = timestamp.add(const Duration(hours: 7));
    final year = wib.year.toString().padLeft(4, '0');
    final month = wib.month.toString().padLeft(2, '0');
    final day = wib.day.toString().padLeft(2, '0');

    CatalogSnapshot.fromJson({
      'snapshotAt': rawTimestamp,
      'businessDate': '$year-$month-$day',
      'availabilityScope': catalogAvailabilityScope,
      'items': <Object>[],
    });

    final rawPushcarts = response['eligiblePushcarts'];

    if (rawPushcarts is! List) {
      throw const FormatException('Invalid eligible pushcarts');
    }

    final pushcarts = <EligiblePushcart>[];
    final ids = <String>{};
    final codes = <String>{};

    for (final raw in rawPushcarts) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Invalid pushcart');
      }

      final rawId = raw['id'];
      final code = raw['code'];

      if (rawId is! String ||
          !_uuid.hasMatch(rawId) ||
          code is! String ||
          code.trim().isEmpty) {
        throw const FormatException('Invalid pushcart identity');
      }

      final id = rawId.toLowerCase();

      if (!ids.add(id) || !codes.add(code)) {
        throw const FormatException('Duplicate pushcart identity');
      }

      pushcarts.add(EligiblePushcart(id: id, code: code));
    }

    return CatalogEligibilitySnapshot(
      snapshotAt: timestamp,
      pushcarts: pushcarts,
    );
  }
}

// Application-scoped instance. Session invalidation is
// connected during the cart/session integration checkpoint.
final catalogService = CatalogService(ApiClient());

final sharedCatalogState = CatalogState(
  loader: catalogService.fetchRawCatalog,
);
