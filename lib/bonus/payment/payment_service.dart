import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../core/network/server_exceptions.dart';

/// The worker refused the payment request ("not-owner", "already-paid", ...).
class PaymentRejected implements Exception {
  const PaymentRejected(this.code);
  final String code;
  @override
  String toString() => 'PaymentRejected($code)';
}

/// Bonus B3, same pattern as orders: the app writes paymentRequests/{id},
/// the laptop worker (which holds the Stripe secret key) answers on the same
/// document. The app never sends an amount: the worker uses the stored total.
class PaymentService {
  PaymentService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const answerTimeout = Duration(seconds: 30);

  /// Creates (or reuses) the Stripe PaymentIntent; returns its client secret.
  Future<String> start(String uid, String orderId) async {
    final answer = await _request(uid, orderId, 'start');
    return answer['clientSecret'] as String;
  }

  /// Asks the worker to check the payment with Stripe; returns the order's
  /// paymentStatus ("paid", "pending" or "failed").
  Future<String> confirm(String uid, String orderId) async {
    final answer = await _request(uid, orderId, 'confirm');
    return answer['paymentStatus'] as String? ?? 'pending';
  }

  Future<Map<String, dynamic>> _request(String uid, String orderId, String action) async {
    final ref = _db.collection('paymentRequests').doc();
    final started = DateTime.now();
    try {
      await ref.set({
        'uid': uid,
        'orderId': orderId,
        'action': action,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 10));
      final remaining = answerTimeout - DateTime.now().difference(started);
      final answer = await ref
          .snapshots()
          .map((s) => s.data())
          .firstWhere((d) => d != null && d['status'] != 'pending')
          .timeout(remaining.isNegative ? Duration.zero : remaining);
      if (answer!['status'] != 'done') throw PaymentRejected(answer['errorCode'] as String? ?? 'unknown');
      return answer;
    } on TimeoutException {
      throw const ServerTimeout();
    }
  }
}
