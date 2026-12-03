import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/async_view.dart';
import '../../menu/models/meal.dart';
import '../../menu/providers/menu_provider.dart';
import '../../menu/widgets/meal_image.dart';
import '../../shell/widgets/shell_scope.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';

/// Cart tab (screen #7): lines saved in sqflite, quantity +/-, swipe to
/// delete with Undo, animated total bar, Checkout.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartProvider>();
    return Scaffold(
      appBar: shellAppBar(context, l.cart_title),
      body: AsyncView(
        isLoading: false,
        isEmpty: cart.isEmpty,
        emptyMessage: l.cart_empty,
        emptyLottie: 'assets/lottie/empty.json',
        child: ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: cart.items.length,
          itemBuilder: (context, i) => _CartLine(item: cart.items[i]),
        ),
      ),
      bottomNavigationBar: _TotalBar(cart: cart),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final meal = context.select<MenuProvider, Meal?>((m) => m.mealById(item.mealId));
    final name = meal?.localizedName(lang) ?? item.name;
    final cart = context.read<CartProvider>();

    return Dismissible(
      key: ValueKey(item.mealId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 24),
        color: theme.colorScheme.errorContainer,
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onErrorContainer),
      ),
      onDismissed: (_) {
        final removed = cart.remove(item.mealId);
        if (removed == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(l.cart_removed(name)),
            action: SnackBarAction(label: l.cart_undo, onPressed: () => cart.restore(removed.$1, removed.$2)),
          ));
      },
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 8, 6),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: meal != null
                  ? MealImage(url: meal.thumbUrl, width: 64, height: 64)
                  : const SizedBox(width: 64, height: 64, child: Icon(Icons.restaurant)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: theme.textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    l.cart_unitPrice(formatMillimes(item.unitPriceMillimes, lang)),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    formatMillimes(item.lineTotal, lang),
                    style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l.meal_decrease,
              icon: Icon(item.qty == 1 ? Icons.delete_outline : Icons.remove_circle_outline),
              onPressed: () => cart.setQty(item.mealId, item.qty - 1),
            ),
            SizedBox(width: 24, child: Text('${item.qty}', textAlign: TextAlign.center, style: theme.textTheme.titleMedium)),
            IconButton(
              tooltip: l.meal_increase,
              icon: const Icon(Icons.add_circle_outline),
              onPressed: item.qty < CartProvider.maxQty ? () => cart.setQty(item.mealId, item.qty + 1) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Total + Checkout. Slides in (height) when the cart gets its first line.
class _TotalBar extends StatelessWidget {
  const _TotalBar({required this.cart});
  final CartProvider cart;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      height: cart.isEmpty ? 0 : 84,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.cart_total(cart.count), style: theme.textTheme.bodySmall),
                    Text(formatMillimes(cart.totalMillimes, lang), style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                icon: const Icon(Icons.arrow_forward),
                label: Text(l.cart_checkout),
                // Root navigator: checkout covers the shell (no bottom bar).
                onPressed: () => Navigator.of(context, rootNavigator: true).pushNamed(Routes.checkout),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
