import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../menu/models/meal.dart';
import '../models/cart_item.dart';
import '../services/cart_repository.dart';

/// The cart of the signed-in user, saved in sqflite on every change.
/// Follows the user through ChangeNotifierProxyProvider: loaded on sign-in,
/// emptied (memory AND database rows) on logout.
class CartProvider extends ChangeNotifier {
  CartProvider(this._repo);

  final CartRepository _repo;
  static const maxQty = 20;

  String? _uid;
  List<CartItem> _items = const [];

  List<CartItem> get items => _items;
  bool get isEmpty => _items.isEmpty;

  /// Number of portions (badge on the Cart tab).
  int get count => _items.fold(0, (sum, i) => sum + i.qty);
  int get totalMillimes => _items.fold(0, (sum, i) => sum + i.lineTotal);

  int qtyOf(String mealId) {
    for (final i in _items) {
      if (i.mealId == mealId) return i.qty;
    }
    return 0;
  }

  void setUser(String? uid) {
    if (uid == _uid) return;
    final previous = _uid;
    _uid = uid;
    // Runs after the current build (the proxy calls this during a build).
    scheduleMicrotask(() async {
      if (uid == null) {
        _items = const [];
        notifyListeners();
        if (previous != null) await _repo.clear(previous);
        return;
      }
      final loaded = await _repo.load(uid);
      if (_uid != uid) return; // user changed while loading
      _items = loaded;
      notifyListeners();
    });
  }

  /// Adds [qty] portions, merging with an existing line. Returns the number
  /// actually added (the line is capped at [maxQty]).
  int add(Meal meal, int qty) {
    final current = qtyOf(meal.id);
    final added = (current + qty).clamp(0, maxQty) - current;
    if (added <= 0) return 0;
    if (current == 0) {
      _items = [..._items, CartItem(mealId: meal.id, name: meal.name, unitPriceMillimes: meal.priceMillimes, qty: added)];
    } else {
      _items = [
        for (final i in _items) i.mealId == meal.id ? i.copyWith(qty: current + added, unitPriceMillimes: meal.priceMillimes) : i,
      ];
    }
    _changed();
    return added;
  }

  void setQty(String mealId, int qty) {
    if (qty < 1) {
      remove(mealId);
      return;
    }
    _items = [for (final i in _items) i.mealId == mealId ? i.copyWith(qty: qty.clamp(1, maxQty)) : i];
    _changed();
  }

  /// Removes a line and returns it with its position (for Undo).
  (CartItem, int)? remove(String mealId) {
    final index = _items.indexWhere((i) => i.mealId == mealId);
    if (index < 0) return null;
    final removed = _items[index];
    _items = [..._items]..removeAt(index);
    _changed();
    return (removed, index);
  }

  void restore(CartItem item, int index) {
    if (qtyOf(item.mealId) > 0) return;
    _items = [..._items]..insert(index.clamp(0, _items.length), item);
    _changed();
  }

  void clear() {
    _items = const [];
    _changed();
  }

  /// Updates the price snapshots from the live menu before checkout.
  /// Returns false when something changed (price, or meal unavailable /
  /// removed): the user must look at the cart again.
  bool refreshPrices(Meal? Function(String id) mealById) {
    var unchanged = true;
    final next = <CartItem>[];
    for (final i in _items) {
      final meal = mealById(i.mealId);
      if (meal == null || !meal.available) {
        unchanged = false; // dropped
        continue;
      }
      if (meal.priceMillimes != i.unitPriceMillimes) unchanged = false;
      next.add(i.copyWith(unitPriceMillimes: meal.priceMillimes, name: meal.name));
    }
    if (!unchanged) {
      _items = next;
      _changed();
    }
    return unchanged;
  }

  void _changed() {
    notifyListeners();
    final uid = _uid;
    if (uid != null) unawaited(_repo.save(uid, _items));
  }
}
