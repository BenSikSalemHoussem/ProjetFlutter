import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../../core/utils/money.dart';
import '../models/meal.dart';
import 'meal_image.dart';

/// One row of the menu list: picture (Hero), localized name, price,
/// an "Unavailable" chip, and a quick-add button.
class MealCard extends StatelessWidget {
  const MealCard({super.key, required this.meal, required this.onTap, required this.onQuickAdd});

  final Meal meal;
  final VoidCallback onTap;
  final VoidCallback onQuickAdd;

  /// Same tag on the card and on the detail screen: Flutter flies the picture.
  static String heroTag(String mealId) => 'meal-$mealId';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 6),
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            // Greyed out (but still tappable) when the admin marks it unavailable.
            AnimatedOpacity(
              opacity: meal.available ? 1 : 0.4,
              duration: const Duration(milliseconds: 400),
              child: Hero(
                tag: heroTag(meal.id),
                child: MealImage(url: meal.thumbUrl, width: 104, height: 104),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
                child: AnimatedOpacity(
                  opacity: meal.available ? 1 : 0.55,
                  duration: const Duration(milliseconds: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.localizedName(lang),
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatMillimes(meal.priceMillimes, lang),
                        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
                      ),
                      if (!meal.available) ...[
                        const SizedBox(height: 6),
                        Chip(
                          label: Text(l.menu_unavailable),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          avatar: const Icon(Icons.block, size: 16),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l.menu_quickAdd,
              icon: const Icon(Icons.add_shopping_cart),
              onPressed: meal.available ? onQuickAdd : null,
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
