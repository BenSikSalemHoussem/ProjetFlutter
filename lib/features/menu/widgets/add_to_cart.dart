import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../core/widgets/snack.dart';
import '../models/meal.dart';

/// Single entry point used by the menu card and the detail screen.
/// M2: confirms with a SnackBar only. M3 plugs the real cart in here:
/// `context.read<CartProvider>().add(meal, qty)`.
void addToCart(BuildContext context, Meal meal, int qty) {
  final l = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  showMessageSnack(context, l.menu_added(qty, meal.localizedName(lang)));
}
