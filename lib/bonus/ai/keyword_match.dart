import '../../features/menu/models/meal.dart';
import 'ai_service.dart';

/// Fallback when Gemini cannot answer (no network to Gemini, overloaded,
/// timeout): scores each meal with FR/EN/AR keywords. Never empty: with no
/// match it returns one dish from each of 3 categories ("chef's suggestion").
class KeywordMatch {
  KeywordMatch._();

  static const _categoryWords = {
    'Chicken': ['poulet', 'chicken', 'دجاج', 'volaille'],
    'Beef': ['boeuf', 'bœuf', 'viande', 'beef', 'meat', 'لحم', 'kefta', 'agneau'],
    'Seafood': ['poisson', 'fish', 'mer', 'seafood', 'crevette', 'crevettes', 'prawn', 'shrimp', 'calamar', 'thon', 'tuna', 'سمك', 'بحري', 'جمبري'],
    'Pasta': ['pates', 'pâtes', 'pasta', 'spaghetti', 'linguine', 'معكرونة', 'مكرونة'],
    'Dessert': ['dessert', 'sucre', 'sucré', 'gateau', 'gâteau', 'sweet', 'cake', 'chocolat', 'chocolate', 'حلو', 'حلوى', 'تحلية'],
  };
  static const _spicyWords = ['epice', 'épicé', 'epicee', 'épicée', 'piquant', 'piquante', 'spicy', 'hot', 'حار', 'harissa'];
  static const _spicyDishes = ['curry', 'chilli', 'chili', 'tandoori', 'cajun', 'harissa', 'spic', 'jerk', 'shawarma', 'kefta', 'massaman', 'rendang'];

  static const _matchReason = {'fr': 'Correspond à votre demande.', 'en': 'Matches what you asked for.', 'ar': 'يتوافق مع طلبك.'};
  static const _chefReason = {'fr': 'Suggestion du chef.', 'en': "Chef's suggestion.", 'ar': 'اقتراح الطاهي.'};

  static List<String> _words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.length >= 3)
      .toList();

  static List<AiSuggestion> match(String text, List<Meal> meals, String locale) {
    final asked = _words(text);
    bool has(List<String> list) => asked.any(list.contains);
    final spicy = has(_spicyWords);
    final lang = _matchReason.containsKey(locale) ? locale : 'fr';

    final scored = <(Meal, int)>[];
    for (final m in meals) {
      var score = 0;
      if (has(_categoryWords[m.category] ?? const [])) score += 3;
      final names = _words('${m.name} ${m.nameFr} ${m.nameAr}');
      if (spicy && _spicyDishes.any((d) => names.any((n) => n.startsWith(d)))) score += 2;
      score += 2 * asked.where((w) => w.length >= 4 && names.contains(w)).length;
      if (score > 0) scored.add((m, score));
    }
    if (scored.isNotEmpty) {
      scored.sort((a, b) => b.$2 != a.$2 ? b.$2 - a.$2 : a.$1.priceMillimes - b.$1.priceMillimes);
      return [
        for (final (m, _) in scored.take(AiService.maxSuggestions)) AiSuggestion(m.id, _matchReason[lang]!),
      ];
    }
    final picks = <AiSuggestion>[];
    for (final cat in ['Chicken', 'Beef', 'Seafood', 'Pasta', 'Dessert']) {
      final m = meals.where((x) => x.category == cat).firstOrNull;
      if (m != null) picks.add(AiSuggestion(m.id, _chefReason[lang]!));
      if (picks.length == AiService.maxSuggestions) break;
    }
    return picks;
  }
}
