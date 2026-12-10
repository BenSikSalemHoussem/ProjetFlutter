import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/bonus/offline/cached_meal_db_api.dart';
import 'package:foodorder/bonus/offline/recipe_cache.dart';
import 'package:foodorder/features/menu/models/recipe.dart';
import 'package:foodorder/features/menu/services/meal_db_api.dart';

Map<String, dynamic> body(String instructions) => {
      'meals': [
        {'idMeal': '1', 'strArea': 'Tunisian', 'strInstructions': instructions, 'strIngredient1': 'tuna', 'strMeasure1': '1 can'}
      ]
    };

class MemoryCache implements RecipeCache {
  final Map<String, CachedRecipe> rows = {};
  @override
  Future<CachedRecipe?> read(String id) async => rows[id];
  @override
  Future<void> write(String id, Map<String, dynamic> json, DateTime fetchedAt) async =>
      rows[id] = CachedRecipe(json, fetchedAt);
}

/// Network double: answers [answer], or throws [error]; counts calls.
class FakeNetwork extends HttpMealDbApi {
  FakeNetwork({this.answer, this.error});
  Map<String, dynamic>? answer;
  Object? error;
  int calls = 0;
  @override
  Future<Map<String, dynamic>> fetchRecipeJson(String id) async {
    calls++;
    if (error != null) throw error!;
    return answer!;
  }
}

void main() {
  final now = DateTime(2026, 12, 10, 12);
  late MemoryCache cache;
  setUp(() => cache = MemoryCache());

  CachedMealDbApi api(FakeNetwork net) => CachedMealDbApi(network: net, cache: cache, now: () => now);

  test('nothing cached: network, then saved', () async {
    final net = FakeNetwork(answer: body('fresh'));
    final r = await api(net).getRecipe('1');
    await Future<void>.delayed(Duration.zero); // cache write is not awaited
    expect(r.instructions, 'fresh');
    expect(r.offlineCopyFrom, isNull);
    expect(cache.rows['1']!.fetchedAt, now);
  });

  test('cached less than 7 days ago: no network call', () async {
    cache.rows['1'] = CachedRecipe(body('cached'), now.subtract(const Duration(days: 6)));
    final net = FakeNetwork(answer: body('fresh'));
    final r = await api(net).getRecipe('1');
    expect(r.instructions, 'cached');
    expect(r.offlineCopyFrom, isNull);
    expect(net.calls, 0);
  });

  test('older than 7 days and online: refreshed', () async {
    cache.rows['1'] = CachedRecipe(body('old'), now.subtract(const Duration(days: 8)));
    final r = await api(FakeNetwork(answer: body('fresh'))).getRecipe('1');
    await Future<void>.delayed(Duration.zero);
    expect(r.instructions, 'fresh');
    expect(cache.rows['1']!.fetchedAt, now);
  });

  test('older than 7 days and offline: the old copy, marked', () async {
    final fetched = now.subtract(const Duration(days: 30));
    cache.rows['1'] = CachedRecipe(body('old'), fetched);
    for (final error in [const SocketException('no route'), TimeoutException('slow')]) {
      final r = await api(FakeNetwork(error: error)).getRecipe('1');
      expect(r.instructions, 'old');
      expect(r.offlineCopyFrom, fetched);
    }
  });

  test('offline with nothing cached: the network error (screen shows Retry)', () async {
    expect(api(FakeNetwork(error: const SocketException('x'))).getRecipe('1'), throwsA(isA<SocketException>()));
  });

  test('unknown meal is not cached', () async {
    final net = FakeNetwork(answer: {'meals': null});
    await expectLater(api(net).getRecipe('1'), throwsA(isA<RecipeNotFound>()));
    expect(cache.rows, isEmpty);
  });
}
