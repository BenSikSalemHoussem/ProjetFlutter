import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../features/orders/models/order.dart';
import '../../features/orders/models/order_status.dart';
import 'stripe_gateway.dart';

/// Shown under a card order that is not paid yet (sheet closed, card
/// declined, app closed): opens the payment sheet again for the same order.
class PayNowButton extends StatefulWidget {
  const PayNowButton({super.key, required this.order});
  final Order order;

  static bool shownFor(Order order) =>
      order.paymentMethod == 'card' && order.paymentStatus == PaymentStatus.pending;

  @override
  State<PayNowButton> createState() => _PayNowButtonState();
}

class _PayNowButtonState extends State<PayNowButton> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    await const StripeGateway().pay(context, widget.order.id);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FilledButton.tonalIcon(
        onPressed: _busy ? null : _pay,
        icon: _busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.credit_card),
        label: Text(l.payment_payNow),
      ),
    );
  }
}
