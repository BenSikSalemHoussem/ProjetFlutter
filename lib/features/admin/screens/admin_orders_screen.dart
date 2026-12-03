import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../core/widgets/placeholder_view.dart';

/// Admin: all orders by status (M3). Only shown in the Drawer to admins.
class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).admin_ordersTitle)),
        body: const PlaceholderView(milestone: 'M3', icon: Icons.admin_panel_settings),
      );
}
