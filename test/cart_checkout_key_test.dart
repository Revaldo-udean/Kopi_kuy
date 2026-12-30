import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';

void main() {
  final cart = Cart.instance;

  String key({
    String channel = 'ANTAR_KUY',
    String session = 'customer-A',
  }) =>
      cart.checkoutKeyFor(
        channel: channel,
        customerSession: session,
      );

  setUp(() {
    cart.clear();
    cart.setPoint('Lobby', 'Campus', 'Wait here');
    cart.setCoupon(null);
  });

  test('identical checkout reuses key', () {
    final first = key();
    expect(key(), first);
  });

  test('changed delivery point creates new key', () {
    final first = key();
    cart.setPoint('Other lobby', 'Campus', 'Wait here');
    expect(key(), isNot(first));
  });

  test('changed coupon creates new key', () {
    final first = key();
    cart.setCoupon(coupons.first);
    expect(key(), isNot(first));
  });

  test('changed channel creates new key', () {
    final first = key();
    expect(key(channel: 'PICKUP_OR_DIRECT'), isNot(first));
  });

  test('changed customer session creates new key', () {
    final first = key();
    expect(key(session: 'customer-B'), isNot(first));
  });

  test('successful checkout clears pending key', () {
    final first = key();
    cart.completeCheckout(first);
    expect(key(), isNot(first));
  });
}
