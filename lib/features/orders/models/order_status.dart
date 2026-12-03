import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Kitchen status. Stored as snake_case codes; moves one step forward only
/// (the Firestore rules enforce it too).
enum OrderStatus {
  received('received'),
  preparing('preparing'),
  onTheWay('on_the_way'),
  delivered('delivered');

  const OrderStatus(this.code);
  final String code;

  static OrderStatus fromCode(String? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => OrderStatus.received);

  /// The next step, or null when delivered.
  OrderStatus? get next => this == delivered ? null : values[index + 1];

  String label(AppLocalizations l) => switch (this) {
        received => l.status_received,
        preparing => l.status_preparing,
        onTheWay => l.status_onTheWay,
        delivered => l.status_delivered,
      };
}

enum PaymentStatus {
  none('none'),
  pending('pending'),
  paid('paid'),
  failed('failed');

  const PaymentStatus(this.code);
  final String code;

  static PaymentStatus fromCode(String? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => PaymentStatus.none);

  String label(AppLocalizations l) => switch (this) {
        none => l.payment_none,
        pending => l.payment_pending,
        paid => l.payment_paid,
        failed => l.payment_failed,
      };
}
