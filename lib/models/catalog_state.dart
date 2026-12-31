import 'dart:async';

import 'package:flutter/foundation.dart';

import 'catalog_snapshot.dart';

enum CatalogStatus {
  idle,
  loading,
  refreshing,
  ready,
  empty,
  error,
  stale,
}

typedef CatalogLoader = Future<Object?> Function();

class CatalogState extends ChangeNotifier {
  CatalogState({
    required CatalogLoader loader,
    DateTime Function()? clock,
    this.maxAge = const Duration(seconds: 60),
    this.maxFutureSkew = const Duration(seconds: 5),
  })  : _loader = loader,
        _clock = clock ?? DateTime.now {
    if (maxAge <= Duration.zero || maxFutureSkew < Duration.zero) {
      throw ArgumentError('Invalid catalog freshness policy');
    }
  }

  final CatalogLoader _loader;
  final DateTime Function() _clock;

  final Duration maxAge;
  final Duration maxFutureSkew;

  CatalogSnapshot? _snapshot;
  CatalogStatus _status = CatalogStatus.idle;
  int _generation = 0;
  bool _disposed = false;
  Timer? _expiryTimer;

  CatalogSnapshot? get snapshot => _snapshot;

  CatalogStatus get status {
    if ((_status == CatalogStatus.ready || _status == CatalogStatus.empty) &&
        !isFresh) {
      return CatalogStatus.stale;
    }

    return _status;
  }

  bool get isFresh {
    final current = _snapshot;

    if (current == null) {
      return false;
    }

    return _isSnapshotFresh(current);
  }

  bool _isSnapshotFresh(CatalogSnapshot current) {
    final age = _clock().toUtc().difference(
          current.snapshotAt,
        );

    final wib = _clock().toUtc().add(const Duration(hours: 7));
    final year = wib.year.toString().padLeft(4, '0');
    final month = wib.month.toString().padLeft(2, '0');
    final day = wib.day.toString().padLeft(2, '0');
    final businessDate = '$year-$month-$day';

    return age >= -maxFutureSkew &&
        age < maxAge &&
        current.businessDate == businessDate;
  }

  bool get canCheckout =>
      status == CatalogStatus.ready &&
      isFresh &&
      (_snapshot?.items.any(
            (product) => product.isAvailable,
          ) ??
          false);

  bool get isBusy =>
      status == CatalogStatus.loading || status == CatalogStatus.refreshing;

  String? get errorMessage => status == CatalogStatus.error
      ? 'Katalog tidak dapat dimuat. Silakan coba lagi.'
      : null;

  bool _isCurrent(int generation) => !_disposed && generation == _generation;

  void _scheduleExpiry(int generation) {
    _expiryTimer?.cancel();

    final current = _snapshot;

    if (current == null) {
      return;
    }

    final now = _clock().toUtc();
    final ageRemaining = maxAge - now.difference(current.snapshotAt);

    final wib = now.add(const Duration(hours: 7));
    final nextMidnight = DateTime.utc(
      wib.year,
      wib.month,
      wib.day + 1,
    ).subtract(const Duration(hours: 7));

    final dateRemaining = nextMidnight.difference(now);

    final remaining =
        ageRemaining < dateRemaining ? ageRemaining : dateRemaining;

    _expiryTimer = Timer(
      remaining > Duration.zero ? remaining : Duration.zero,
      () {
        if (!_isCurrent(generation)) {
          return;
        }

        if (!isFresh) {
          _status = CatalogStatus.stale;
          notifyListeners();
        }
      },
    );
  }

  Future<bool> refresh() async {
    if (_disposed) {
      return false;
    }

    final generation = ++_generation;

    _expiryTimer?.cancel();

    _status =
        _snapshot == null ? CatalogStatus.loading : CatalogStatus.refreshing;

    notifyListeners();

    if (!_isCurrent(generation)) {
      return false;
    }

    try {
      final raw = await _loader();

      if (!_isCurrent(generation)) {
        return false;
      }

      final next = CatalogSnapshot.fromJson(raw);

      if (!_isSnapshotFresh(next)) {
        _status = CatalogStatus.stale;
        notifyListeners();
        return false;
      }

      final previous = _snapshot;

      if (previous != null && next.snapshotAt.isBefore(previous.snapshotAt)) {
        _status = CatalogStatus.error;
        notifyListeners();
        return false;
      }

      _snapshot = next;

      _status = next.items.isEmpty ? CatalogStatus.empty : CatalogStatus.ready;

      _scheduleExpiry(generation);

      notifyListeners();

      return _isCurrent(generation) && status == CatalogStatus.ready;
    } catch (_) {
      if (!_isCurrent(generation)) {
        return false;
      }

      _status = CatalogStatus.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> refreshForCheckout() async {
    final refreshed = await refresh();

    return refreshed && canCheckout;
  }

  void invalidateSession() {
    if (_disposed) {
      return;
    }

    ++_generation;

    _expiryTimer?.cancel();
    _snapshot = null;
    _status = CatalogStatus.idle;

    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _expiryTimer?.cancel();

    super.dispose();
  }
}
