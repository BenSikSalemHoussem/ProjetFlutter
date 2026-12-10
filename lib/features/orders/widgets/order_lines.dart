import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../bonus/payment/pay_now_button.dart';
import '../../../core/utils/money.dart';
import '../models/order.dart';
import '../models/order_status.dart';

/// The order's lines (frozen names and prices), total and payment badge.
class OrderLines extends StatelessWidget {
  const OrderLines({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in order.items)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${line.qty} × ${line.localizedName(lang)}'),
            trailing: Text(formatMillimes(line.lineTotal, lang)),
          ),
        const Divider(),
        Row(
          children: [
            Expanded(child: Text(l.checkout_total, style: theme.textTheme.titleMedium)),
            Text(formatMillimes(order.totalMillimes, lang), style: theme.textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 8),
        PaymentBadge(order: order),
        if (PayNowButton.shownFor(order)) PayNowButton(order: order),
      ],
    );
  }
}

class PaymentBadge extends StatelessWidget {
  const PaymentBadge({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final failed = order.paymentStatus == PaymentStatus.failed;
    return Chip(
      avatar: Icon(order.paymentMethod == 'cash' ? Icons.payments_outlined : Icons.credit_card, size: 18),
      label: Text(order.paymentStatus.label(l)),
      backgroundColor: failed ? scheme.errorContainer : null,
      visualDensity: VisualDensity.compact,
    );
  }
}
