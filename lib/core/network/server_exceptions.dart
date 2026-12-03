/// The laptop worker did not answer in time (stopped, or the phone's request
/// never reached Firestore). The request then expires: no order is created.
class ServerTimeout implements Exception {
  const ServerTimeout();
}

/// The worker refused an order request. [code] is a stable code from
/// worker/src/pricing.js or validate.js ("meal-unavailable", "expired", ...).
class OrderRejected implements Exception {
  const OrderRejected(this.code, [this.mealId]);
  final String code;
  final String? mealId;

  @override
  String toString() => 'OrderRejected($code, $mealId)';
}
