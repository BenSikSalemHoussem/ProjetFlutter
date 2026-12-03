import 'package:flutter/material.dart';

import '../../../app/route_args.dart';
import '../../menu/screens/meal_detail_screen.dart';
import '../../menu/screens/menu_screen.dart';

/// NESTED navigation: the Menu tab has its own Navigator, so opening a meal
/// keeps the bottom bar visible. HeroController makes Hero work inside it.
class MenuTabNavigator extends StatelessWidget {
  const MenuTabNavigator({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  static const menu = '/';
  static const meal = 'meal';

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      observers: [HeroController()],
      initialRoute: menu,
      onGenerateRoute: (settings) {
        final Widget page = settings.name == meal
            ? MealDetailScreen(args: settings.arguments as MealArgs)
            : const MenuScreen();
        return MaterialPageRoute(builder: (_) => page, settings: settings);
      },
    );
  }
}
