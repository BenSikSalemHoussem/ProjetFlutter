/// Recipe content from TheMealDB (`lookup.php?i={idMeal}`): ingredients and
/// instructions only. Prices and names come from Firestore, never from here.
class Recipe {
  const Recipe({
    required this.id,
    required this.instructions,
    required this.area,
    required this.youtubeUrl,
    required this.ingredients,
    this.offlineCopyFrom,
  });

  final String id;
  final String instructions;
  final String area;
  final String youtubeUrl;
  final List<Ingredient> ingredients;

  /// Set when the network failed and an older cached copy is shown instead
  /// (bonus B1): the date that copy was downloaded.
  final DateTime? offlineCopyFrom;

  Recipe asOfflineCopy(DateTime fetchedAt) => Recipe(
        id: id,
        instructions: instructions,
        area: area,
        youtubeUrl: youtubeUrl,
        ingredients: ingredients,
        offlineCopyFrom: fetchedAt,
      );

  /// Parses the raw API body. TheMealDB answers `{"meals": null}` for an
  /// unknown id: that becomes [RecipeNotFound].
  factory Recipe.fromMealDbJson(Map<String, dynamic> json) {
    final meals = json['meals'];
    if (meals is! List || meals.isEmpty) throw const RecipeNotFound();
    final m = meals.first as Map<String, dynamic>;

    // The API has no ingredients array: it has 20 flat slots
    // strIngredient1..20 / strMeasure1..20, many of them "" or null.
    final ingredients = <Ingredient>[];
    for (var i = 1; i <= 20; i++) {
      final name = (m['strIngredient$i'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;
      final measure = (m['strMeasure$i'] as String?)?.trim() ?? '';
      ingredients.add(Ingredient(name: name, measure: measure));
    }

    return Recipe(
      id: m['idMeal'] as String? ?? '',
      instructions: (m['strInstructions'] as String? ?? '').trim(),
      area: m['strArea'] as String? ?? '',
      youtubeUrl: m['strYoutube'] as String? ?? '',
      ingredients: ingredients,
    );
  }
}

class Ingredient {
  const Ingredient({required this.name, required this.measure});
  final String name;
  final String measure;
}

/// TheMealDB has no recipe for this id.
class RecipeNotFound implements Exception {
  const RecipeNotFound();
}
