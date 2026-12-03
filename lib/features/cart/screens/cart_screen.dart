import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../core/widgets/placeholder_view.dart';
import '../../shell/widgets/shell_scope.dart';

/// Cart tab (M3: lines from sqflite, quantities, total, checkout button).
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: shellAppBar(context, AppLocalizations.of(context).cart_title),
        body: const PlaceholderView(milestone: 'M3', icon: Icons.shopping_cart),
      );
}
