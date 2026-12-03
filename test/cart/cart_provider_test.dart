import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/features/cart/models/cart_item.dart';
import 'package:foodorder/features/cart/providers/cart_provider.dart';
import 'package:foodorder/features/cart/services/cart_repository.dart';
import 'package:foodorder/features/menu/models/meal.dart';

class FakeRepo implements CartRepository {
  final rows = <String, List<CartItem>>{};
  @override
  Future<List<CartItem>> load(String uid) async => rows[uid] ?? [];
  @override
  Future<void> save(String uid, List<CartItem> items) async => rows[uid] = [...items];
  @override
  Future<void> clear(String uid) async => rows.remove(uid);
}

Meal meal(String id, int price, {bool available = true}) => Meal(
    id: id, name: 'M$id', nameFr: '', nameAr: '', category: 'Beef', thumbUrl: '', priceMillimes: price, available: available);

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeRepo repo;
  late CartProvider cart;

  setUp(() async {
    repo = FakeRepo();
    cart = CartProvider(repo)..setUser('u1');
    await settle();
  });

  test('add merges the same meal and caps the line at 20', () {
    expect(cart.add(meal('1', 10000), 3), 3);
    expect(cart.add(meal('1', 10000), 2), 2);
    expect(cart.items.single.qty, 5);
    expect(cart.add(meal('1', 10000), 30), 15);
    expect(cart.add(meal('1', 10000), 1), 0);
    expect(cart.count, 20);
  });

  test('totals and saving to the repository', () async {
    cart.add(meal('1', 10000), 2);
    cart.add(meal('2', 8500), 1);
    expect(cart.totalMillimes, 28500);
    await settle();
    expect(repo.rows['u1'], hasLength(2));
  });

  test('remove then restore at the same place (Undo)', () {
    cart.add(meal('1', 1000), 1);
    cart.add(meal('2', 1000), 1);
    final removed = cart.remove('1')!;
    expect(cart.items.map((i) => i.mealId), ['2']);
    cart.restore(removed.$1, removed.$2);
    expect(cart.items.map((i) => i.mealId), ['1', '2']);
  });

  test('setQty 0 removes the line', () {
    cart.add(meal('1', 1000), 2);
    cart.setQty('1', 0);
    expect(cart.isEmpty, isTrue);
  });

  test('refreshPrices updates prices and drops unavailable meals', () {
    cart.add(meal('1', 1000), 1);
    cart.add(meal('2', 1000), 1);
    final live = {'1': meal('1', 1000), '2': meal('2', 1000)};
    expect(cart.refreshPrices((id) => live[id]), isTrue);
    live['1'] = meal('1', 1500);
    live['2'] = meal('2', 1000, available: false);
    expect(cart.refreshPrices((id) => live[id]), isFalse);
    expect(cart.items.single.unitPriceMillimes, 1500);
  });

  test('logout empties the cart and deletes the rows; next user loads theirs', () async {
    cart.add(meal('1', 1000), 1);
    await settle();
    repo.rows['u2'] = [const CartItem(mealId: '9', name: 'X', unitPriceMillimes: 1, qty: 1)];
    cart.setUser(null);
    await settle();
    expect(cart.isEmpty, isTrue);
    expect(repo.rows.containsKey('u1'), isFalse);
    cart.setUser('u2');
    await settle();
    expect(cart.items.single.mealId, '9');
  });
}
