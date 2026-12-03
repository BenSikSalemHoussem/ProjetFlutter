import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../core/widgets/placeholder_view.dart';
import '../../shell/widgets/shell_scope.dart';

/// Orders tab with a TabBar: active / past (M3 fills the lists).
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: shellAppBar(
          context,
          l.orders_title,
          bottom: TabBar(tabs: [Tab(text: l.orders_active), Tab(text: l.orders_past)]),
        ),
        body: const TabBarView(
          children: [
            PlaceholderView(milestone: 'M3', icon: Icons.delivery_dining),
            PlaceholderView(milestone: 'M3', icon: Icons.history),
          ],
        ),
      ),
    );
  }
}
