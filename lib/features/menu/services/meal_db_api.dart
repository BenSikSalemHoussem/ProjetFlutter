import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../models/recipe.dart';

/// REST access to TheMealDB. Abstract so a fake can replace it in tests.
abstract class MealDbApi {
  /// Throws [RecipeNotFound], [ApiException], SocketException or TimeoutException.
  Future<Recipe> getRecipe(String id);
}

class HttpMealDbApi implements MealDbApi {
  HttpMealDbApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 10);

  @override
  Future<Recipe> getRecipe(String id) async => Recipe.fromMealDbJson(await fetchRecipeJson(id));

  /// The raw API body (the offline cache stores it as is).
  Future<Map<String, dynamic>> fetchRecipeJson(String id) async {
    final uri = Uri.parse('${AppConfig.mealDbBaseUrl}/lookup.php?i=${Uri.encodeQueryComponent(id)}');
    final response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) throw ApiException(response.statusCode);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }
}
