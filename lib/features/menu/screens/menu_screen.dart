import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../core/widgets/async_view.dart';
import '../../shell/widgets/menu_tab_navigator.dart';
import '../../shell/widgets/shell_scope.dart';
import '../models/meal.dart';
import '../providers/menu_provider.dart';
import '../widgets/add_to_cart.dart';
import '../widgets/category_label.dart';
import '../widgets/meal_card.dart';

/// Menu tab root (screen #5): one tab per category, each a list of meals
/// streamed from Firestore through MenuProvider.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const categories = MenuProvider.categories;
    return DefaultTabController(
      length: categories.length,
      child: Scaffold(
        appBar: shellAppBar(
          context,
          l.menu_title,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final c in categories) Tab(text: categoryLabel(l, c))],
          ),
        ),
        body: Consumer<MenuProvider>(
          builder: (context, menu, _) {
            final byCategory = menu.mealsByCategory;
            return TabBarView(
              children: [
                for (final c in categories)
                  AsyncView(
                    isLoading: menu.isLoading,
                    error: menu.error,
                    onRetry: menu.retry,
                    isEmpty: byCategory[c]!.isEmpty,
                    emptyMessage: l.menu_empty,
                    child: _MealList(key: PageStorageKey(c), meals: byCategory[c]!),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MealList extends StatelessWidget {
  const _MealList({super.key, required this.meals});
  final List<Meal> meals;

  @override
  Widget build(BuildContext context) {
    // Sorted by the name the user actually reads (FR/AR differ from EN order).
    final lang = Localizations.localeOf(context).languageCode;
    final sorted = [...meals]..sort((a, b) => a.localizedName(lang).compareTo(b.localizedName(lang)));
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: sorted.length,
      itemBuilder: (context, i) {
        final meal = sorted[i];
        return MealCard(
          meal: meal,
          // Nested navigator: Navigator.of(context) is the Menu tab's own one,
          // so the bottom bar stays visible on the detail screen.
          onTap: () => Navigator.of(context).pushNamed(
            MenuTabNavigator.meal,
            arguments: MealArgs(meal.id, heroTag: MealCard.heroTag(meal.id)),
          ),
          onQuickAdd: () => addToCart(context, meal, 1),
        );
      },
    );
  }
}
