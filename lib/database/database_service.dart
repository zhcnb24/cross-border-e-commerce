import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_core.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    final dir = await getApplicationSupportDirectory();
    final path = p.join(dir.path, 'qianqiu_service.db');
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        platform TEXT NOT NULL,
        price REAL NOT NULL,
        image_url TEXT NOT NULL,
        product_url TEXT NOT NULL,
        search_keyword TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE price_history(
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        product_title TEXT NOT NULL,
        platform TEXT NOT NULL,
        price REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        image_url TEXT NOT NULL,
        product_url TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE favorites(
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        label TEXT NOT NULL,
        category TEXT NOT NULL,
        product_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE recent_searches(
        keyword TEXT PRIMARY KEY,
        searched_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings(
        id INTEGER PRIMARY KEY,
        payload TEXT NOT NULL
      )
    ''');
  }

  Future<void> upsert(String table, Map<String, Object?> values) async {
    final db = await database;
    await db.insert(table, values, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<void> transaction(Future<void> Function(Transaction txn) action) async {
    final db = await database;
    await db.transaction((txn) async => action(txn));
  }

  Future<String> backup() async {
    final db = await database;
    final products = await db.query('products');
    final priceHistory = await db.query('price_history');
    final favorites = await db.query('favorites');
    final recentSearches = await db.query('recent_searches');
    final settings = await db.query('settings');
    final payload = jsonEncode({
      'products': products,
      'price_history': priceHistory,
      'favorites': favorites,
      'recent_searches': recentSearches,
      'settings': settings,
    });
    AppLogger.info('Database backup generated', payload: payload.length);
    return payload;
  }

  Future<void> restore(String payload) async {
    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    final db = await database;
    await db.transaction((txn) async {
      for (final table in ['products', 'price_history', 'favorites', 'recent_searches', 'settings']) {
        await txn.delete(table);
        final rows = (decoded[table] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
        for (final row in rows) {
          await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }

  Future<void> clearCache() async {
    final db = await database;
    await db.delete('products');
    await db.delete('recent_searches');
  }
}
