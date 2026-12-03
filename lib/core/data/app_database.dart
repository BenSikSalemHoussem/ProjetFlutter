import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// The phone's local SQLite database (sqflite), opened once.
///  - cart_items: the cart, so it survives app restarts (M3).
///  - meal_details: recipe cache for the offline bonus (B1). Created now so
///    B1 needs no migration.
class AppDatabase {
  AppDatabase._();

  static const _name = 'foodorder.db';
  static const _version = 1;
  static Future<Database>? _db;

  static Future<Database> get instance => _db ??= _open();

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _name);
    return openDatabase(
      path,
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cart_items (
            uid TEXT NOT NULL,
            meal_id TEXT NOT NULL,
            name TEXT NOT NULL,
            unit_price INTEGER NOT NULL,
            qty INTEGER NOT NULL,
            PRIMARY KEY (uid, meal_id)
          )''');
        await db.execute('''
          CREATE TABLE meal_details (
            id TEXT PRIMARY KEY,
            json TEXT NOT NULL,
            fetched_at INTEGER NOT NULL
          )''');
      },
      // Later schema changes go here, by version number.
      onUpgrade: (db, oldVersion, newVersion) async {},
    );
  }
}
