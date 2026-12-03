import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../app/route_args.dart';
import '../../../core/widgets/placeholder_view.dart';
import '../../shell/widgets/menu_tab_navigator.dart';
import '../../shell/widgets/shell_scope.dart';

/// Menu tab root. M1: placeholder + a button that opens a meal INSIDE the
/// tab's nested navigator. M2 replaces the body with the TabBar of categories.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: shellAppBar(context, l.menu_title),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const PlaceholderView(milestone: 'M2', icon: Icons.restaurant_menu),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(220, 48)),
            icon: const Icon(Icons.open_in_new),
            label: Text(l.menu_sampleMeal),
            // Nested navigator: Navigator.of(context) is the Menu tab's own one.
            onPressed: () => Navigator.of(context).pushNamed(MenuTabNavigator.meal, arguments: const MealArgs('52772')),
          ),
        ],
      ),
    );
  }
}
