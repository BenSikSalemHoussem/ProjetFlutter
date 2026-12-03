import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../app/routes.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/async_view.dart';
import '../../shell/widgets/shell_scope.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../providers/orders_provider.dart';

/// Orders tab (screen #10): TabBar Active / Past, live from Firestore.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final orders = context.watch<OrdersProvider>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: shellAppBar(
          context,
          l.orders_title,
          bottom: TabBar(tabs: [Tab(text: l.orders_active), Tab(text: l.orders_past)]),
        ),
        body: TabBarView(
          children: [
            for (final list in [orders.activeOrders, orders.pastOrders])
              AsyncView(
                isLoading: orders.isLoading,
                error: orders.error,
                onRetry: orders.retry,
                isEmpty: list.isEmpty,
                emptyMessage: l.orders_empty,
                emptyLottie: 'assets/lottie/empty.json',
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  itemBuilder: (context, i) => OrderTile(order: list[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, this.onTap, this.trailing});
  final Order order;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final date = order.createdAt == null ? '' : DateFormat.yMMMd(locale.toString()).add_Hm().format(order.createdAt!);
    final failed = order.paymentStatus == PaymentStatus.failed;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap ??
            () => Navigator.of(context, rootNavigator: true)
                .pushNamed(Routes.orderTracking, arguments: OrderArgs(order.id)),
        leading: CircleAvatar(
          backgroundColor: order.isActive ? scheme.primaryContainer : scheme.surfaceVariant,
          child: Icon(order.isActive ? Icons.delivery_dining : (failed ? Icons.error_outline : Icons.check)),
        ),
        title: Text(l.order_number(order.number)),
        subtitle: Text('$date\n${l.order_portions(order.portions)} · ${formatMillimes(order.totalMillimes, locale.languageCode)}'),
        isThreeLine: true,
        trailing: trailing ??
            Chip(
              label: Text(failed ? order.paymentStatus.label(l) : order.status.label(l)),
              visualDensity: VisualDensity.compact,
            ),
      ),
    );
  }
}
