import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Translated tab title for a Firestore category code ("Beef", ...).
String categoryLabel(AppLocalizations l, String category) {
  switch (category) {
    case 'Beef':
      return l.menu_catBeef;
    case 'Chicken':
      return l.menu_catChicken;
    case 'Seafood':
      return l.menu_catSeafood;
    case 'Pasta':
      return l.menu_catPasta;
    case 'Dessert':
      return l.menu_catDessert;
  }
  return category;
}
