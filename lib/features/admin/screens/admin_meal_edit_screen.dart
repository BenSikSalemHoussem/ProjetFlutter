import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../app/route_args.dart';
import '../../../core/widgets/placeholder_view.dart';

/// Admin: edit a meal's price and availability (M3).
class AdminMealEditScreen extends StatelessWidget {
  const AdminMealEditScreen({super.key, required this.args});
  final MealArgs args;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).admin_mealEditTitle)),
        body: PlaceholderView(milestone: 'M3', argument: 'mealId=${args.mealId}', icon: Icons.edit),
      );
}
