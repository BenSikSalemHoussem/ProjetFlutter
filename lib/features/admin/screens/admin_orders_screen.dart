import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../app/routes.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/snack.dart';
import '../../menu/models/meal.dart';
import '../../menu/providers/menu_provider.dart';
import '../../menu/widgets/category_label.dart';
import '../../menu/widgets/meal_image.dart';
import '../../orders/models/order.dart';
import '../providers/admin_provider.dart';

/// Admin (screen #14), opened from the Drawer by admins only.
/// Tab 1: open orders, moved one status forward. Tab 2: meals (price, availability).
class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.admin_ordersTitle),
          bottom: TabBar(tabs: [Tab(text: l.admin_tabOrders), Tab(text: l.admin_tabMeals)]),
        ),
        body: const TabBarView(children: [_OrdersTab(), _MealsTab()]),
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final admin = context.watch<AdminProvider>();
    final orders = admin.openOrders;
    return AsyncView(
      isLoading: admin.ordersLoading,
      error: admin.ordersError,
      onRetry: admin.retry,
      isEmpty: orders.isEmpty,
      emptyMessage: l.admin_noOrders,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: orders.length,
        itemBuilder: (context, i) => _AdminOrderCard(order: orders[i]),
      ),
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({required this.order});
  final Order order;

  Future<void> _advance(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final next = order.status.next!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.order_number(order.number)),
        content: Text(l.admin_confirmMove(next.label(l))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.common_ok)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final admin = context.read<AdminProvider>();
    if (await admin.advanceStatus(order)) {
      if (context.mounted) showMessageSnack(context, l.admin_moved(order.number, next.label(l)));
    } else if (context.mounted && admin.error != null) {
      showErrorSnack(context, admin.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final next = order.status.next;
    final offline = context.select<ConnectivityService, bool>((c) => c.isOffline);
    final busy = context.select<AdminProvider, bool>((a) => a.isLoading);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('${l.order_number(order.number)} · ${order.customerName}', style: theme.textTheme.titleSmall)),
                Chip(label: Text(order.status.label(l)), visualDensity: VisualDensity.compact),
              ],
            ),
            for (final line in order.items) Text('${line.qty} × ${line.localizedName(lang)}'),
            const SizedBox(height: 4),
            Text('${order.address} · ${order.phone}', style: theme.textTheme.bodySmall),
            if (order.note.isNotEmpty) Text('“${order.note}”', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(
              '${formatMillimes(order.totalMillimes, lang)} · ${order.paymentStatus.label(l)}',
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
            ),
            if (next != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(l.admin_moveTo(next.label(l))),
                  onPressed: offline || busy ? null : () => _advance(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MealsTab extends StatelessWidget {
  const _MealsTab();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final menu = context.watch<MenuProvider>();
    final meals = [
      for (final c in MenuProvider.categories) ...menu.mealsByCategory[c]!,
    ];
    return AsyncView(
      isLoading: menu.isLoading,
      error: menu.error,
      onRetry: menu.retry,
      isEmpty: meals.isEmpty,
      child: ListView.builder(
        itemCount: meals.length,
        itemBuilder: (context, i) {
          final Meal meal = meals[i];
          return ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: MealImage(url: meal.thumbUrl, width: 48, height: 48),
            ),
            title: Text(meal.localizedName(lang)),
            subtitle: Text('${categoryLabel(l, meal.category)} · ${formatMillimes(meal.priceMillimes, lang)}'),
            trailing: meal.available
                ? const Icon(Icons.check_circle_outline, color: Colors.green)
                : Icon(Icons.block, color: Theme.of(context).colorScheme.error),
            onTap: () => Navigator.of(context).pushNamed(Routes.adminMealEdit, arguments: MealArgs(meal.id)),
          );
        },
      ),
    );
  }
}
