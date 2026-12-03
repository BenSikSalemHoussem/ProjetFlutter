import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/features/orders/models/order_status.dart';

void main() {
  test('codes match Firestore and the worker', () {
    expect(OrderStatus.values.map((s) => s.code), ['received', 'preparing', 'on_the_way', 'delivered']);
    expect(OrderStatus.fromCode('on_the_way'), OrderStatus.onTheWay);
    expect(OrderStatus.fromCode('weird'), OrderStatus.received);
  });

  test('next moves one step and stops at delivered', () {
    expect(OrderStatus.received.next, OrderStatus.preparing);
    expect(OrderStatus.onTheWay.next, OrderStatus.delivered);
    expect(OrderStatus.delivered.next, isNull);
  });
}
