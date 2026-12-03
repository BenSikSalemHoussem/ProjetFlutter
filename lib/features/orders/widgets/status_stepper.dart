import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import '../models/order.dart';
import '../models/order_status.dart';

/// Vertical stepper of the 4 kitchen statuses. The current step grows and
/// changes color (AnimatedContainer); reached steps show their time with a
/// fade-in (AnimatedOpacity). Rebuilt live by the order stream.
class StatusStepper extends StatelessWidget {
  const StatusStepper({super.key, required this.order});
  final Order order;

  static const _icons = {
    OrderStatus.received: Icons.receipt_long,
    OrderStatus.preparing: Icons.soup_kitchen,
    OrderStatus.onTheWay: Icons.delivery_dining,
    OrderStatus.delivered: Icons.home,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final time = DateFormat.Hm(Localizations.localeOf(context).toString());
    final current = order.status.index;

    return Column(
      children: [
        for (final status in OrderStatus.values) ...[
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutBack,
                    width: status.index == current ? 60 : 40,
                    height: status.index == current ? 60 : 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: status.index < current
                          ? scheme.primaryContainer
                          : status.index == current
                              ? scheme.primary
                              : scheme.surfaceVariant,
                    ),
                    child: Icon(
                      status.index < current ? Icons.check : _icons[status],
                      size: status.index == current ? 30 : 20,
                      color: status.index == current
                          ? scheme.onPrimary
                          : status.index < current
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status.label(l),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: status.index == current ? FontWeight.w700 : FontWeight.w400,
                    color: status.index <= current ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              AnimatedOpacity(
                opacity: order.statusTimes[status] != null ? 1 : 0,
                duration: const Duration(milliseconds: 600),
                child: Text(
                  order.statusTimes[status] != null ? time.format(order.statusTimes[status]!) : '--:--',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (status != OrderStatus.delivered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 31),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 2,
                  height: 18,
                  color: status.index < current ? scheme.primary : scheme.outlineVariant,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
