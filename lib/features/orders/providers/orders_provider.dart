import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/l10n/messages.dart';
import '../../../core/network/server_exceptions.dart';
import '../../../core/utils/firebase_error_messages.dart';
import '../../cart/providers/cart_provider.dart';
import '../../menu/providers/menu_provider.dart';
import '../models/order.dart';
import '../services/orders_service.dart';

/// The signed-in user's orders (live) and the checkout action.
/// Follows the user through ChangeNotifierProxyProvider; reset on logout.
class OrdersProvider extends ChangeNotifier {
  OrdersProvider(this._service);

  final OrdersService _service;
  OrdersService get service => _service;

  String? _uid;
  StreamSubscription<List<Order>>? _sub;
  List<Order> _orders = const [];
  bool _isLoading = false;
  Msg? _error;
  bool _isPlacing = false;
  Msg? _checkoutError;
  String? _checkoutErrorMealId;

  List<Order> get orders => _orders;
  List<Order> get activeOrders => _orders.where((o) => o.isActive).toList();
  List<Order> get pastOrders => _orders.where((o) => !o.isActive).toList();
  bool get isLoading => _isLoading;
  Msg? get error => _error;

  bool get isPlacing => _isPlacing;
  Msg? get checkoutError => _checkoutError;

  /// Meal named in a "meal unavailable" refusal, to show its name.
  String? get checkoutErrorMealId => _checkoutErrorMealId;

  Order? orderById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    scheduleMicrotask(() {
      if (_uid != uid) return;
      uid == null ? _reset() : _listen(uid);
    });
  }

  void retry() {
    final uid = _uid;
    if (uid != null) _listen(uid);
  }

  void _listen(String uid) {
    _sub?.cancel();
    _isLoading = _orders.isEmpty;
    _error = null;
    notifyListeners();
    _sub = _service.watchMyOrders(uid).listen(
      (orders) {
        _orders = orders;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e, StackTrace st) {
        debugPrint('orders stream error: $e\n$st');
        _isLoading = false;
        _error = messageForError(e);
        notifyListeners();
      },
    );
  }

  void _reset() {
    _sub?.cancel();
    _sub = null;
    _orders = const [];
    _isLoading = false;
    _error = null;
    _isPlacing = false;
    _checkoutError = null;
    notifyListeners();
  }

  /// Places the order. Returns the order id and whether the payment step is
  /// done (cash: always; card: paid), or null with [checkoutError] set.
  /// Payment ([pay]) runs only once the worker has created the order.
  Future<({String orderId, bool paid})?> checkout({
    required CartProvider cart,
    required MenuProvider menu,
    required String address,
    required String phone,
    required String note,
    required String paymentMethod,
    required Future<bool> Function(String orderId) pay,
  }) async {
    final uid = _uid;
    if (uid == null || _isPlacing) return null;
    _isPlacing = true;
    _checkoutError = null;
    _checkoutErrorMealId = null;
    notifyListeners();
    try {
      // 1. Prices or availability changed since the meals were added?
      if (!cart.refreshPrices(menu.mealById)) {
        _checkoutError = Msg.pricesChanged;
        return null;
      }
      if (cart.isEmpty) return null;
      // 2. Ask the worker to create the order.
      final orderId = await _service.placeOrder(
        uid: uid,
        items: cart.items,
        address: address,
        phone: phone,
        note: note,
        paymentMethod: paymentMethod,
      );
      // 3. Payment (cash: nothing to do). 4. Empty the cart.
      // The order exists now: the cart is emptied even if the card payment
      // is cancelled (the order then waits, with a Pay now button).
      final paid = await pay(orderId);
      cart.clear();
      return (orderId: orderId, paid: paid);
    } catch (e, st) {
      debugPrint('checkout failed: $e\n$st');
      _checkoutError = messageForError(e);
      if (e is OrderRejected) _checkoutErrorMealId = e.mealId;
      return null;
    } finally {
      _isPlacing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
