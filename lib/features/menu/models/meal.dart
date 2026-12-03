import 'package:cloud_firestore/cloud_firestore.dart';

/// A meal on sale, read from Firestore `meals/{id}` (the id is TheMealDB idMeal).
/// Firestore owns everything about selling: names, category, picture, price, availability.
class Meal {
  const Meal({
    required this.id,
    required this.name,
    required this.nameFr,
    required this.nameAr,
    required this.category,
    required this.thumbUrl,
    required this.priceMillimes,
    required this.available,
  });

  final String id;
  final String name;
  final String nameFr;
  final String nameAr;
  final String category;
  final String thumbUrl;
  final int priceMillimes;
  final bool available;

  /// Name in the app language; falls back to English when a translation is missing.
  String localizedName(String languageCode) {
    final translated = switch (languageCode) {
      'fr' => nameFr,
      'ar' => nameAr,
      _ => name,
    };
    return translated.isEmpty ? name : translated;
  }

  factory Meal.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Meal(
      id: doc.id,
      name: d['name'] as String? ?? '',
      nameFr: d['nameFr'] as String? ?? '',
      nameAr: d['nameAr'] as String? ?? '',
      category: d['category'] as String? ?? '',
      thumbUrl: d['thumbUrl'] as String? ?? '',
      priceMillimes: (d['priceMillimes'] as num?)?.toInt() ?? 0,
      available: d['available'] as bool? ?? false,
    );
  }
}
