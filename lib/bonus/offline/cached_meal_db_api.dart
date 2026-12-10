import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../features/menu/models/recipe.dart';
import '../../features/menu/services/meal_db_api.dart';
import 'recipe_cache.dart';

/// Bonus B1: TheMealDB with a recipe cache on the phone (sqflite).
///
///   cached and younger than 7 days  -> cache, no network at all
///   otherwise                        -> network, then saved in the cache
///   network fails + older copy       -> that copy, marked offlineCopyFrom
///   network fails + nothing cached   -> the network error (error + Retry)
class CachedMealDbApi implements MealDbApi {
  CachedMealDbApi({HttpMealDbApi? network, RecipeCache? cache, DateTime Function()? now})
      : _network = network ?? HttpMealDbApi(),
        _cache = cache ?? SqfliteRecipeCache(),
        _now = now ?? DateTime.now;

  static const maxAge = Duration(days: 7);

  final HttpMealDbApi _network;
  final RecipeCache _cache;
  final DateTime Function() _now;

  @override
  Future<Recipe> getRecipe(String id) async {
    final cached = await _readCache(id);
    if (cached != null && _now().difference(cached.fetchedAt) < maxAge) {
      return Recipe.fromMealDbJson(cached.json);
    }
    try {
      final json = await _network.fetchRecipeJson(id);
      final recipe = Recipe.fromMealDbJson(json); // throws RecipeNotFound: not cached
      unawaited(_cache.write(id, json, _now()).catchError((Object e) => debugPrint('cache write failed: $e')));
      return recipe;
    } on Object catch (e) {
      if (cached != null && _isNetworkError(e)) {
        return Recipe.fromMealDbJson(cached.json).asOfflineCopy(cached.fetchedAt);
      }
      rethrow;
    }
  }

  /// A broken cache must never break the screen: treat it as empty.
  Future<CachedRecipe?> _readCache(String id) async {
    try {
      return await _cache.read(id);
    } catch (e) {
      debugPrint('cache read failed: $e');
      return null;
    }
  }

  static bool _isNetworkError(Object e) =>
      e is SocketException || e is TimeoutException || e is http.ClientException;
}
