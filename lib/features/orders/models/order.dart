import 'package:cloud_firestore/cloud_firestore.dart';

import 'order_status.dart';

/// An order, created by the laptop worker in `orders/{id}`. The phone only
/// reads it; the admin moves its status.
class Order {
  const Order({
    required this.id,
    required this.uid,
    required this.customerName,
    required this.items,
    required this.totalMillimes,
    required this.address,
    required this.phone,
    required this.note,
    required this.paymentMethod,
    required this.status,
    required this.paymentStatus,
    required this.statusTimes,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final String customerName;
  final List<OrderLine> items;
  final int totalMillimes;
  final String address;
  final String phone;
  final String note;
  final String paymentMethod;
  final OrderStatus status;
  final PaymentStatus paymentStatus;

  /// When each status was reached.
  final Map<OrderStatus, DateTime> statusTimes;
  final DateTime? createdAt;

  /// Short number shown to people (the full id is too long to read aloud).
  String get number => id.substring(0, id.length < 6 ? id.length : 6).toUpperCase();

  bool get isActive => status != OrderStatus.delivered && paymentStatus != PaymentStatus.failed;

  int get portions => items.fold(0, (total, line) => total + line.qty);

  factory Order.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final times = <OrderStatus, DateTime>{};
    final rawTimes = d['statusTimestamps'];
    if (rawTimes is Map) {
      rawTimes.forEach((code, value) {
        if (value is Timestamp) times[OrderStatus.fromCode(code as String)] = value.toDate();
      });
    }
    return Order(
      id: doc.id,
      uid: d['uid'] as String? ?? '',
      customerName: d['customerName'] as String? ?? '',
      items: [
        for (final raw in (d['items'] as List? ?? const []))
          if (raw is Map) OrderLine.fromMap(Map<String, dynamic>.from(raw)),
      ],
      totalMillimes: (d['totalMillimes'] as num?)?.toInt() ?? 0,
      address: d['address'] as String? ?? '',
      phone: d['phone'] as String? ?? '',
      note: d['note'] as String? ?? '',
      paymentMethod: d['paymentMethod'] as String? ?? 'cash',
      status: OrderStatus.fromCode(d['status'] as String?),
      paymentStatus: PaymentStatus.fromCode(d['paymentStatus'] as String?),
      statusTimes: times,
      // null for a split second while the server timestamp is pending.
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// A line with the name and price frozen when the order was created.
class OrderLine {
  const OrderLine({
    required this.mealId,
    required this.name,
    required this.nameFr,
    required this.nameAr,
    required this.unitPriceMillimes,
    required this.qty,
  });

  final String mealId;
  final String name;
  final String nameFr;
  final String nameAr;
  final int unitPriceMillimes;
  final int qty;

  int get lineTotal => unitPriceMillimes * qty;

  String localizedName(String lang) {
    final t = switch (lang) { 'fr' => nameFr, 'ar' => nameAr, _ => name };
    return t.isEmpty ? name : t;
  }

  factory OrderLine.fromMap(Map<String, dynamic> m) => OrderLine(
        mealId: m['mealId'] as String? ?? '',
        name: m['name'] as String? ?? '',
        nameFr: m['nameFr'] as String? ?? '',
        nameAr: m['nameAr'] as String? ?? '',
        unitPriceMillimes: (m['unitPriceMillimes'] as num?)?.toInt() ?? 0,
        qty: (m['qty'] as num?)?.toInt() ?? 0,
      );
}
