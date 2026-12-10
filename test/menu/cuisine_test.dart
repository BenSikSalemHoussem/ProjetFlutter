import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/features/menu/models/cuisine.dart';

void main() {
  test('translated into the app language, English as is', () {
    expect(cuisineName(mealId: '52772', area: 'Japanese', lang: 'fr'), 'Japonaise');
    expect(cuisineName(mealId: '52772', area: 'Japanese', lang: 'ar'), 'ياباني');
    expect(cuisineName(mealId: '52772', area: 'Japanese', lang: 'en'), 'Japanese');
  });
  test('wrong TheMealDB areas are corrected', () {
    expect(cuisineName(mealId: '53251', area: 'Vietnamese', lang: 'fr'), 'Turque');
    expect(cuisineName(mealId: '53359', area: 'India', lang: 'en'), 'Yemeni');
  });
  test('"India" spelling, unknown and empty areas', () {
    expect(cuisineName(mealId: '52806', area: 'India', lang: 'fr'), 'Indienne');
    expect(cuisineName(mealId: '1', area: 'Unknown', lang: 'fr'), '');
    expect(cuisineName(mealId: '1', area: '', lang: 'fr'), '');
    expect(cuisineName(mealId: '1', area: 'Atlantean', lang: 'fr'), 'Atlantean');
  });
}
