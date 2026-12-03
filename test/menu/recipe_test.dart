import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/core/l10n/messages.dart';
import 'package:foodorder/core/network/api_exception.dart';
import 'package:foodorder/core/utils/firebase_error_messages.dart';
import 'package:foodorder/features/menu/models/recipe.dart';
import 'package:foodorder/features/menu/services/meal_db_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _meal() => {
      'idMeal': '52772',
      'strArea': 'Japanese',
      'strInstructions': '  Preheat oven.  ',
      'strYoutube': 'https://youtu.be/x',
      'strIngredient1': 'soy sauce',
      'strMeasure1': '3/4 cup',
      'strIngredient2': ' water ',
      'strMeasure2': null,
      'strIngredient3': '',
      'strMeasure3': ' ',
      'strIngredient4': null,
      'strIngredient20': 'sugar',
      'strMeasure20': '1 tsp',
    };

void main() {
  group('Recipe.fromMealDbJson', () {
    test('reads the 20 flat slots and skips empty or null ones', () {
      final r = Recipe.fromMealDbJson({'meals': [_meal()]});
      expect(r.id, '52772');
      expect(r.area, 'Japanese');
      expect(r.instructions, 'Preheat oven.');
      expect(r.ingredients.map((i) => i.name), ['soy sauce', 'water', 'sugar']);
      expect(r.ingredients.map((i) => i.measure), ['3/4 cup', '', '1 tsp']);
    });

    test('{"meals": null} is RecipeNotFound', () {
      expect(() => Recipe.fromMealDbJson({'meals': null}), throwsA(isA<RecipeNotFound>()));
    });
  });

  group('HttpMealDbApi', () {
    test('calls lookup.php with the id and parses the body', () async {
      late Uri called;
      final api = HttpMealDbApi(client: MockClient((req) async {
        called = req.url;
        return http.Response(jsonEncode({'meals': [_meal()]}), 200);
      }));
      final r = await api.getRecipe('52772');
      expect(called.path, endsWith('/lookup.php'));
      expect(called.queryParameters['i'], '52772');
      expect(r.ingredients, hasLength(3));
    });

    test('non-200 throws ApiException, mapped to "unavailable"', () async {
      final api = HttpMealDbApi(client: MockClient((_) async => http.Response('oops', 503)));
      await expectLater(api.getRecipe('1'), throwsA(isA<ApiException>()));
      expect(messageForError(const ApiException(503)), Msg.unavailable);
    });

    test('network and timeout errors get their own messages', () {
      expect(messageForError(http.ClientException('no route')), Msg.network);
      expect(messageForError(TimeoutException('slow')), Msg.timeout);
    });
  });
}
