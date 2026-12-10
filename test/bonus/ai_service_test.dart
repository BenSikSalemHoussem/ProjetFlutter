import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/bonus/ai/ai_service.dart';

void main() {
  test('answer from Gemini', () {
    final a = AiService.parseAnswer({
      'status': 'done',
      'source': 'ai',
      'suggestions': [
        {'mealId': '52806', 'reason': ' Bien épicé. '},
        {'mealId': '52795', 'reason': 'Doux et parfumé.'},
      ],
    });
    expect(a.fromFallback, isFalse);
    expect(a.suggestions.map((s) => s.mealId), ['52806', '52795']);
    expect(a.suggestions.first.reason, 'Bien épicé.');
  });

  test('keyword fallback is flagged; bad items are skipped', () {
    final a = AiService.parseAnswer({
      'source': 'fallback',
      'suggestions': [
        {'mealId': '', 'reason': 'x'},
        'not a map',
        {'mealId': '1'},
      ],
    });
    expect(a.fromFallback, isTrue);
    expect(a.suggestions.single.mealId, '1');
    expect(a.suggestions.single.reason, '');
  });

  test('no suggestions field -> empty list', () {
    expect(AiService.parseAnswer({'source': 'ai'}).suggestions, isEmpty);
  });
}
