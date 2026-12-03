import '../../../core/data/app_database.dart';
import '../models/cart_item.dart';

/// Where the cart is stored. One implementation (sqflite); the interface
/// lets tests use an in-memory fake.
abstract class CartRepository {
  Future<List<CartItem>> load(String uid);
  Future<void> save(String uid, List<CartItem> items);
  Future<void> clear(String uid);
}

class SqfliteCartRepository implements CartRepository {
  @override
  Future<List<CartItem>> load(String uid) async {
    final db = await AppDatabase.instance;
    final rows = await db.query('cart_items', where: 'uid = ?', whereArgs: [uid], orderBy: 'rowid');
    return rows.map(CartItem.fromRow).toList();
  }

  /// Replaces this user's rows in one transaction (all or nothing).
  @override
  Future<void> save(String uid, List<CartItem> items) async {
    final db = await AppDatabase.instance;
    await db.transaction((txn) async {
      await txn.delete('cart_items', where: 'uid = ?', whereArgs: [uid]);
      for (final item in items) {
        await txn.insert('cart_items', item.toRow(uid));
      }
    });
  }

  @override
  Future<void> clear(String uid) async {
    final db = await AppDatabase.instance;
    await db.delete('cart_items', where: 'uid = ?', whereArgs: [uid]);
  }
}
