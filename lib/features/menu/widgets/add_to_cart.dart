import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/snack.dart';
import '../../cart/providers/cart_provider.dart';
import '../models/meal.dart';

/// Single entry point used by the menu card and the detail screen.
/// Returns true when something was added (false when the line is already
/// at the maximum of 20).
bool addToCart(BuildContext context, Meal meal, int qty) {
  final l = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  final added = context.read<CartProvider>().add(meal, qty);
  if (added == 0) {
    showMessageSnack(context, l.cart_maxReached(CartProvider.maxQty));
    return false;
  }
  showMessageSnack(context, l.menu_added(added, meal.localizedName(lang)));
  return true;
}
