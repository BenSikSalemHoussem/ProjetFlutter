import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../app/route_args.dart';
import '../../../core/widgets/placeholder_view.dart';

/// Root route, filled in M3. Receives a typed [OrderArgs].
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.args});
  final OrderArgs args;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).confirmation_title)),
        body: PlaceholderView(milestone: 'M3', argument: 'orderId=${args.orderId}', icon: Icons.check_circle),
      );
}
