import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../core/utils/firebase_error_messages.dart';
import '../../../core/widgets/async_view.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_lines.dart';
import '../widgets/status_stepper.dart';

/// Order tracking (screen #11): live status of one order. Root route, so a
/// notification tap (M4) can open it over any tab.
class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, required this.args});
  final OrderArgs args;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  late Stream<Order?> _order;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() => _order = context.read<OrdersProvider>().service.watchOrder(widget.args.orderId);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return StreamBuilder<Order?>(
      stream: _order,
      builder: (context, snap) {
        final order = snap.data;
        return Scaffold(
          appBar: AppBar(title: Text(order == null ? l.tracking_title : l.order_number(order.number))),
          body: AsyncView(
            isLoading: snap.connectionState == ConnectionState.waiting,
            error: snap.hasError ? messageForError(snap.error!) : null,
            onRetry: () => setState(_subscribe),
            isEmpty: snap.hasData && order == null,
            emptyMessage: l.tracking_notFound,
            child: order == null
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      StatusStepper(order: order),
                      const SizedBox(height: 24),
                      Text(l.tracking_details, style: theme.textTheme.titleMedium),
                      OrderLines(order: order),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.home_outlined),
                        title: Text(order.address),
                        subtitle: Text(order.phone),
                      ),
                      if (order.note.isNotEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.edit_note),
                          title: Text(order.note),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
