import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../../core/network/server_exceptions.dart';
import '../../cart/models/cart_item.dart';
import '../models/order.dart';

/// Orders in Firestore. The phone cannot create an order: it writes a
/// request in `orderRequests`, and the laptop worker answers in that same
/// document ("done" + orderId, or "rejected" + code).
class OrdersService {
  OrdersService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// The worker refuses requests older than 30 s; the phone waits a bit longer.
  static const writeTimeout = Duration(seconds: 15);
  static const answerTimeout = Duration(seconds: 40);

  /// Sends the request and waits for the worker. Returns the order id
  /// (same as the request id). Throws [ServerTimeout] or [OrderRejected].
  Future<String> placeOrder({
    required String uid,
    required List<CartItem> items,
    required String address,
    required String phone,
    required String note,
    required String paymentMethod,
  }) async {
    final ref = _db.collection('orderRequests').doc();
    final started = DateTime.now();

    // Only ids and quantities: the worker reads the prices itself.
    try {
      await ref.set({
        'uid': uid,
        'items': [for (final i in items) {'mealId': i.mealId, 'qty': i.qty}],
        'address': address,
        'phone': phone,
        'note': note,
        'paymentMethod': paymentMethod,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'clientSentAt': Timestamp.fromDate(started),
      }).timeout(writeTimeout);
    } on TimeoutException {
      // Still queued offline; if it syncs later, the worker sees it as expired.
      throw const ServerTimeout();
    }

    final remaining = answerTimeout - DateTime.now().difference(started);
    try {
      final answer = await ref
          .snapshots()
          .map((s) => s.data())
          .firstWhere((d) => d != null && d['status'] != 'pending')
          .timeout(remaining.isNegative ? Duration.zero : remaining);
      if (answer!['status'] == 'done') return answer['orderId'] as String? ?? ref.id;
      throw OrderRejected(answer['errorCode'] as String? ?? 'unknown', answer['errorMealId'] as String?);
    } on TimeoutException {
      throw const ServerTimeout();
    }
  }

  /// The user's orders, newest first (index orders(uid, createdAt desc)).
  Stream<List<Order>> watchMyOrders(String uid) => _db
      .collection('orders')
      .where('uid', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(Order.fromFirestore).toList());

  Stream<Order?> watchOrder(String id) =>
      _db.collection('orders').doc(id).snapshots().map((s) => s.exists ? Order.fromFirestore(s) : null);
}
