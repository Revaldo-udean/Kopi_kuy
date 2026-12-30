import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/refill_status_policy.dart';

void main() {
  test('APPROVED remains active and processing', () {
    expect(isKnownRefillStatus('APPROVED'), isTrue);
    expect(isRefillActiveStatus('APPROVED'), isTrue);
    expect(isRefillProcessingStatus('APPROVED'), isTrue);
  });

  test('APPROVED does not authorize receipt', () {
    expect(canReceiveRefillStatus('PENDING'), isFalse);
    expect(canReceiveRefillStatus('APPROVED'), isFalse);
    expect(canReceiveRefillStatus('DISPATCHED'), isTrue);
    expect(canReceiveRefillStatus('RECEIVED'), isFalse);
    expect(canReceiveRefillStatus('COMPLETED'), isFalse);
  });

  test('terminal requests are not active', () {
    expect(isRefillActiveStatus('COMPLETED'), isFalse);
    expect(isRefillActiveStatus('REJECTED'), isFalse);
    expect(isRefillProcessingStatus('COMPLETED'), isFalse);
    expect(isKnownRefillStatus('UNKNOWN'), isFalse);
  });

  test('stale polling cannot roll DISPATCHED backwards', () {
    expect(shouldIgnoreRefillTransition('DISPATCHED', 'PENDING'), isTrue);
    expect(shouldIgnoreRefillTransition('DISPATCHED', 'APPROVED'), isTrue);
    expect(shouldIgnoreRefillTransition('DISPATCHED', 'RECEIVED'), isFalse);
  });

  test('valid progress is preserved', () {
    expect(shouldIgnoreRefillTransition('PENDING', 'APPROVED'), isFalse);
    expect(shouldIgnoreRefillTransition('APPROVED', 'DISPATCHED'), isFalse);
    expect(shouldIgnoreRefillTransition('RECEIVED', 'COMPLETED'), isFalse);
    expect(shouldIgnoreRefillTransition('RECEIVED', 'APPROVED'), isTrue);
    expect(shouldIgnoreRefillTransition('COMPLETED', 'PENDING'), isTrue);
    expect(shouldIgnoreRefillTransition('REJECTED', 'DISPATCHED'), isTrue);
  });
}
