import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/meal.dart';

/// Firestore access for the menu. Reading needs a signed-in user (rules).
/// The admin price/availability update lives in AdminProvider (M3).
class MealsService {
  MealsService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _meals => _db.collection('meals');

  /// Live list of all meals, ordered by name. Grouping by category is done in
  /// the provider: ordering by two fields would need a composite index.
  Stream<List<Meal>> watchMeals() => _meals
      .orderBy('name')
      .snapshots()
      .map((snap) => snap.docs.map(Meal.fromFirestore).toList());

  Future<Meal?> getMeal(String id) async {
    final doc = await _meals.doc(id).get();
    return doc.exists ? Meal.fromFirestore(doc) : null;
  }
}
