import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../../../core/l10n/messages.dart';
import '../../../core/state/async_state.dart';
import '../../../core/utils/firebase_error_messages.dart';
import '../../orders/models/order.dart';
import '../../orders/models/order_status.dart';

/// Admin state: every open order (live) and the two admin writes.
/// Active only while the signed-in user is an admin; the Firestore rules
/// refuse these reads and writes to anyone else anyway.
class AdminProvider extends ChangeNotifier with AsyncState {
  AdminProvider({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  StreamSubscription<List<Order>>? _sub;
  bool _active = false;
  List<Order> _orders = const [];
  bool _ordersLoading = false;
  Msg? _ordersError;

  /// Orders the kitchen still has to handle, newest first.
  List<Order> get openOrders => _orders.where((o) => o.status != OrderStatus.delivered).toList();
  bool get ordersLoading => _ordersLoading;
  Msg? get ordersError => _ordersError;

  void setAdmin(bool isAdmin) {
    if (isAdmin == _active) return;
    _active = isAdmin;
    scheduleMicrotask(() {
      if (_active != isAdmin) return;
      isAdmin ? _listen() : _reset();
    });
  }

  void retry() {
    if (_active) _listen();
  }

  /// Cash orders ("none") and paid card orders; unpaid card orders stay
  /// hidden. Delivered ones are filtered here, not in the query, to avoid a
  /// second inequality filter (and a second index).
  void _listen() {
    _sub?.cancel();
    _ordersLoading = _orders.isEmpty;
    _ordersError = null;
    notifyListeners();
    _sub = _db
        .collection('orders')
        .where('paymentStatus', whereIn: [PaymentStatus.none.code, PaymentStatus.paid.code])
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(Order.fromFirestore).toList())
        .listen(
      (orders) {
        _orders = orders;
        _ordersLoading = false;
        _ordersError = null;
        notifyListeners();
      },
      onError: (Object e, StackTrace st) {
        debugPrint('admin orders stream error: $e\n$st');
        _ordersLoading = false;
        _ordersError = messageForError(e);
        notifyListeners();
      },
    );
  }

  void _reset() {
    _sub?.cancel();
    _sub = null;
    _orders = const [];
    _ordersLoading = false;
    _ordersError = null;
    notifyListeners();
  }

  /// Moves the order one step forward (rules check it is exactly one step).
  Future<bool> advanceStatus(Order order) async {
    final next = order.status.next;
    if (next == null) return false;
    await runGuarded(() => _db.collection('orders').doc(order.id).update({
          'status': next.code,
          'statusTimestamps.${next.code}': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }));
    return error == null;
  }

  /// Only price and availability can change (rules too).
  Future<bool> updateMeal(String mealId, {required int priceMillimes, required bool available}) async {
    await runGuarded(() => _db.collection('meals').doc(mealId).update({
          'priceMillimes': priceMillimes,
          'available': available,
          'updatedAt': FieldValue.serverTimestamp(),
        }));
    return error == null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
