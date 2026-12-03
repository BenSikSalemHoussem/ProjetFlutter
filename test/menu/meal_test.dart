import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/features/menu/models/meal.dart';

void main() {
  const meal = Meal(
    id: '52970',
    name: 'Tunisian Orange Cake',
    nameFr: 'Gâteau tunisien à l’orange',
    nameAr: '',
    category: 'Dessert',
    thumbUrl: 'https://example.test/x.jpg',
    priceMillimes: 9000,
    available: true,
  );

  test('localizedName picks the app language', () {
    expect(meal.localizedName('fr'), 'Gâteau tunisien à l’orange');
    expect(meal.localizedName('en'), 'Tunisian Orange Cake');
  });

  test('localizedName falls back to English when a translation is empty', () {
    expect(meal.localizedName('ar'), 'Tunisian Orange Cake');
  });
}
