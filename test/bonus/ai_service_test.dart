import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/bonus/ai/ai_prompt.dart';
import 'package:foodorder/bonus/ai/ai_service.dart';
import 'package:foodorder/bonus/ai/keyword_match.dart';
import 'package:foodorder/features/menu/models/meal.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Meal meal(String id, String name, String fr, String cat, int price) => Meal(
    id: id, name: name, nameFr: fr, nameAr: '', category: cat, thumbUrl: '', priceMillimes: price, available: true);

final meals = [
  meal('1', 'Tandoori Chicken', 'Poulet tandoori', 'Chicken', 27000),
  meal('2', 'Chicken Couscous', 'Couscous au poulet', 'Chicken', 25000),
  meal('3', 'Massaman Beef Curry', 'Curry massaman au bœuf', 'Beef', 33000),
  meal('4', 'Fish Pie', 'Gratin de poisson', 'Seafood', 30000),
  meal('5', 'Chocolate Cake', 'Gâteau au chocolat', 'Dessert', 12000),
];

/// A fake Gemini HTTP answer whose text is [json].
http.Response gemini(String json) => http.Response.bytes(
      utf8.encode(jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': json},
              ],
            },
          },
        ],
      })),
      200,
    );

void main() {
  test('filter: unknown and duplicate ids dropped, empty reason dropped, max 3', () {
    final out = AiService.filterSuggestions([
      {'mealId': '99', 'reason': 'invented'},
      {'mealId': '1', 'reason': 'good'},
      {'mealId': '1', 'reason': 'again'},
      {'mealId': '2', 'reason': ''},
      {'mealId': '3', 'reason': 'x' * 500},
      {'mealId': '4', 'reason': 'fish'},
      {'mealId': '5', 'reason': 'cake'},
    ], meals);
    expect(out.map((s) => s.mealId), ['1', '3', '4']);
    expect(out[1].reason.length, 200);
  });

  test('keyword fallback: "épicé avec du poulet" -> spicy chicken first', () {
    final out = KeywordMatch.match("quelque chose d'épicé avec du poulet", meals, 'fr');
    expect(out.first.mealId, '1');
    expect(out.map((s) => s.mealId), contains('2'));
    expect(out.first.reason, 'Correspond à votre demande.');
  });

  test('keyword fallback: Arabic, English, and chef suggestions when nothing matches', () {
    expect(KeywordMatch.match('أريد سمك', meals, 'ar').first.mealId, '4');
    expect(KeywordMatch.match('something sweet', meals, 'en').first.mealId, '5');
    final chef = KeywordMatch.match('bonjour', meals, 'en');
    expect(chef.map((s) => s.mealId), ['1', '3', '4']);
    expect(chef.first.reason, "Chef's suggestion.");
  });

  test('prompt: menu names in the customer language, price in TND', () {
    expect(jsonDecode(AiPrompt.menu(meals.take(1).toList(), 'fr')), [
      {'id': '1', 'name': 'Poulet tandoori', 'category': 'Chicken', 'priceTnd': 27},
    ]);
    expect(AiPrompt.system('ar'), contains('Arabic'));
  });

  test('Gemini answer is read, sent with the menu and JSON output', () async {
    late Map<String, dynamic> sent;
    final client = MockClient((req) async {
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      expect(req.headers['x-goog-api-key'], 'k');
      return gemini('{"suggestions":[{"mealId":"1","reason":"Bien épicé"},{"mealId":"42","reason":"?"}]}');
    });
    final a = await AiService(client: client, apiKey: 'k').ask(text: 'épicé', locale: 'fr', meals: meals);
    expect(a.fromFallback, isFalse);
    expect(a.suggestions.single.mealId, '1');
    expect(a.suggestions.single.reason, 'Bien épicé');
    expect(sent['generationConfig']['responseMimeType'], 'application/json');
    expect(sent['contents'][0]['parts'][0]['text'], contains('Poulet tandoori'));
  });

  test('503 is retried once, then the answer is used', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return calls == 1 ? http.Response('busy', 503) : gemini('{"suggestions":[{"mealId":"5","reason":"Sucré"}]}');
    });
    final a = await AiService(client: client, apiKey: 'k', retryDelay: Duration.zero)
        .ask(text: 'dessert', locale: 'fr', meals: meals);
    expect(calls, 2);
    expect(a.fromFallback, isFalse);
  });

  test('Gemini error or no key -> keyword fallback', () async {
    final broken = MockClient((_) async => http.Response('nope', 400));
    final a = await AiService(client: broken, apiKey: 'k').ask(text: 'un dessert sucré', locale: 'fr', meals: meals);
    expect(a.fromFallback, isTrue);
    expect(a.suggestions.first.mealId, '5');
    final noKey = await AiService(client: broken, apiKey: '').ask(text: 'poisson', locale: 'fr', meals: meals);
    expect(noKey.fromFallback, isTrue);
    expect(noKey.suggestions.first.mealId, '4');
  });
}
