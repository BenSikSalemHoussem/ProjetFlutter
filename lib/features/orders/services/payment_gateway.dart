import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../bonus/payment/stripe_gateway.dart';

/// How an order is paid. Checkout only calls [pay]; the card payment
/// (Stripe, bonus B3) is a second implementation of the same interface.
abstract class PaymentGateway {
  /// Stored in the order: "cash" or "card".
  String get method;
  String label(AppLocalizations l);
  IconData get icon;

  /// Called once the order exists. Returns true when the payment step is done.
  Future<bool> pay(BuildContext context, String orderId);
}

/// Cash on delivery: nothing to do now, the courier is paid at the door.
class CashGateway implements PaymentGateway {
  const CashGateway();

  @override
  String get method => 'cash';

  @override
  String label(AppLocalizations l) => l.checkout_cash;

  @override
  IconData get icon => Icons.payments_outlined;

  @override
  Future<bool> pay(BuildContext context, String orderId) async => true;
}

/// The payment methods offered at checkout (card = bonus B3).
const List<PaymentGateway> paymentGateways = [CashGateway(), StripeGateway()];
