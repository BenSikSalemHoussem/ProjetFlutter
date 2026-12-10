import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../core/utils/firebase_error_messages.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/async_view.dart';
import '../../../bonus/offline/cached_meal_db_api.dart';
import '../models/cuisine.dart';
import '../models/meal.dart';
import '../models/recipe.dart';
import '../providers/menu_provider.dart';
import '../services/meal_db_api.dart';
import '../widgets/add_to_cart.dart';
import '../widgets/meal_card.dart';
import '../widgets/meal_image.dart';

/// Meal detail (screen #6). Two sources joined by the meal id:
/// - Firestore (through MenuProvider): name, picture, price, availability;
/// - TheMealDB REST API (http + FutureBuilder): ingredients and instructions.
///
/// Used inside the Menu tab's nested navigator and by the root `/meal` route.
class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({super.key, required this.args, this.api});

  final MealArgs args;

  /// Injected in tests; the real HTTP client otherwise.
  final MealDbApi? api;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  // Bonus B1: recipes cached on the phone, readable offline.
  late final MealDbApi _api = widget.api ?? CachedMealDbApi();

  /// Created ONCE here, not in build(): otherwise every rebuild (theme,
  /// price change from Firestore...) would fire a new HTTP request.
  late Future<Recipe> _recipeFuture;

  int _qty = 1;
  bool _justAdded = false;
  Timer? _addedTimer;

  @override
  void initState() {
    super.initState();
    _recipeFuture = _api.getRecipe(widget.args.mealId);
  }

  @override
  void dispose() {
    _addedTimer?.cancel();
    super.dispose();
  }

  void _retry() => setState(() => _recipeFuture = _api.getRecipe(widget.args.mealId));

  void _add(Meal meal) {
    if (!addToCart(context, meal, _qty)) return;
    // Button morph: becomes a green "Added ✓" pill for 1.5 s.
    setState(() => _justAdded = true);
    _addedTimer?.cancel();
    _addedTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _justAdded = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final menu = context.watch<MenuProvider>();
    final meal = menu.mealById(widget.args.mealId);

    // Opened from a notification before the menu stream answered.
    if (meal == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.meal_title)),
        body: AsyncView(
          isLoading: menu.isLoading || (menu.meals.isEmpty && menu.error == null),
          error: menu.error,
          onRetry: menu.retry,
          isEmpty: true,
          emptyMessage: l.meal_notFound,
          child: const SizedBox.shrink(),
        ),
      );
    }

    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            // Dark round background: the arrow stays readable on light photos.
            leading: const Padding(
              padding: EdgeInsets.all(6),
              child: CircleAvatar(backgroundColor: Colors.black45, child: BackButton(color: Colors.white)),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: widget.args.heroTag ?? MealCard.heroTag(meal.id),
                child: MealImage(url: meal.thumbUrl),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.localizedName(lang), style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    formatMillimes(meal.priceMillimes, lang),
                    style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary),
                  ),
                  if (!meal.available) ...[
                    const SizedBox(height: 8),
                    Chip(avatar: const Icon(Icons.block, size: 16), label: Text(l.meal_unavailableHint)),
                  ],
                  const SizedBox(height: 16),
                  _RecipeSection(future: _recipeFuture, onRetry: _retry),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              _QuantitySelector(
                value: _qty,
                enabled: meal.available,
                onChanged: (v) => setState(() => _qty = v),
              ),
              const SizedBox(width: 12),
              Expanded(child: _AddButton(meal: meal, qty: _qty, justAdded: _justAdded, onPressed: () => _add(meal))),
            ],
          ),
        ),
      ),
    );
  }
}

/// The REST part: spinner → error + Retry → ingredients + instructions.
class _RecipeSection extends StatelessWidget {
  const _RecipeSection({required this.future, required this.onRetry});

  final Future<Recipe> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<Recipe>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final notFound = snapshot.error is RecipeNotFound;
          return AsyncView(
            isLoading: false,
            error: notFound ? null : messageForError(snapshot.error!),
            onRetry: onRetry,
            isEmpty: notFound,
            emptyMessage: l.meal_recipeNotFound,
            child: const SizedBox.shrink(),
          );
        }
        final recipe = snapshot.data!;
        final cuisine = cuisineName(
          mealId: recipe.id,
          area: recipe.area,
          lang: Localizations.localeOf(context).languageCode,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (recipe.offlineCopyFrom != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off, size: 16, color: theme.colorScheme.error),
                    const SizedBox(width: 6),
                    Text(
                      l.meal_offlineCopy(DateFormat.yMMMd(Localizations.localeOf(context).toString())
                          .format(recipe.offlineCopyFrom!)),
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                    ),
                  ],
                ),
              ),
            if (cuisine.isNotEmpty) Text(l.meal_area(cuisine), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Text(l.meal_ingredients, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            // The visible "ListView.builder" of the REST requirement. It sits
            // inside the page's scroll view, so it does not scroll by itself.
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: recipe.ingredients.length,
              itemBuilder: (context, i) {
                final ing = recipe.ingredients[i];
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.circle, size: 8),
                  minLeadingWidth: 8,
                  // API text is English: force left-to-right so "5 tbs"
                  // is not shown as "tbs 5" in Arabic.
                  title: Text(ing.name, textDirection: TextDirection.ltr),
                  trailing: Text(ing.measure, textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall),
                );
              },
            ),
            const SizedBox(height: 16),
            Text(l.meal_instructions, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (Localizations.localeOf(context).languageCode != 'en')
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l.meal_recipeLanguage, style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
              ),
            // TheMealDB text is English: keep it left-to-right even in Arabic.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(recipe.instructions, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
            ),
          ],
        );
      },
    );
  }
}

class _QuantitySelector extends StatelessWidget {
  const _QuantitySelector({required this.value, required this.enabled, required this.onChanged});

  static const min = 1;
  static const max = 20;

  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.meal_quantity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l.meal_decrease,
              icon: const Icon(Icons.remove),
              onPressed: enabled && value > min ? () => onChanged(value - 1) : null,
            ),
            SizedBox(
              width: 28,
              child: Text('$value', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            ),
            IconButton(
              tooltip: l.meal_increase,
              icon: const Icon(Icons.add),
              onPressed: enabled && value < max ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Add · 44.000 TND" that morphs into a green "Added ✓" (AnimatedContainer).
class _AddButton extends StatelessWidget {
  const _AddButton({required this.meal, required this.qty, required this.justAdded, required this.onPressed});

  final Meal meal;
  final int qty;
  final bool justAdded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final enabled = meal.available && !justAdded;
    final color = justAdded
        ? Colors.green.shade600
        : meal.available
            ? scheme.primary
            : scheme.onSurface.withOpacity(0.12);
    final fg = justAdded || meal.available ? Colors.white : scheme.onSurface.withOpacity(0.38);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      height: 52,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(justAdded ? 26 : 14)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(justAdded ? 26 : 14),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: justAdded
                  ? Row(
                      key: const ValueKey('added'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, color: fg),
                        const SizedBox(width: 6),
                        Text(l.meal_added, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                      ],
                    )
                  : Text(
                      meal.available
                          ? l.meal_addToCart(formatMillimes(meal.priceMillimes * qty, lang))
                          : l.menu_unavailable,
                      key: const ValueKey('add'),
                      style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
