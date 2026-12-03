import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../app/route_args.dart';
import '../../../core/widgets/placeholder_view.dart';

/// Meal detail (M2: Hero picture, TheMealDB ingredients with FutureBuilder).
class MealDetailScreen extends StatelessWidget {
  const MealDetailScreen({super.key, required this.args});
  final MealArgs args;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).meal_title)),
        body: PlaceholderView(milestone: 'M2', argument: 'mealId=${args.mealId}', icon: Icons.ramen_dining),
      );
}
