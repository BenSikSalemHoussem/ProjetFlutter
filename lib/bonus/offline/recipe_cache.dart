import 'dart:convert';

import '../../core/data/app_database.dart';

/// One cached TheMealDB answer.
class CachedRecipe {
  const CachedRecipe(this.json, this.fetchedAt);
  final Map<String, dynamic> json;
  final DateTime fetchedAt;
}

/// Where recipes are kept on the phone. Abstract so tests use memory.
abstract class RecipeCache {
  Future<CachedRecipe?> read(String id);
  Future<void> write(String id, Map<String, dynamic> json, DateTime fetchedAt);
}

/// sqflite table `meal_details(id, json, fetched_at)` (created in M3, v1).
class SqfliteRecipeCache implements RecipeCache {
  @override
  Future<CachedRecipe?> read(String id) async {
    final db = await AppDatabase.instance;
    final rows = await db.query('meal_details', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return CachedRecipe(
      jsonDecode(row['json'] as String) as Map<String, dynamic>,
      DateTime.fromMillisecondsSinceEpoch(row['fetched_at'] as int),
    );
  }

  @override
  Future<void> write(String id, Map<String, dynamic> json, DateTime fetchedAt) async {
    final db = await AppDatabase.instance;
    await db.rawInsert(
      'INSERT OR REPLACE INTO meal_details (id, json, fetched_at) VALUES (?, ?, ?)',
      [id, jsonEncode(json), fetchedAt.millisecondsSinceEpoch],
    );
  }
}
