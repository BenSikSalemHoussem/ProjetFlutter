import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../core/widgets/placeholder_view.dart';

/// Root route, filled in M3.
class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).checkout_title)),
        body: const PlaceholderView(milestone: 'M3', icon: Icons.payment),
      );
}
