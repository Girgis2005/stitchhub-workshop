import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../config/api_config.dart';

class OfflineService {
  static Database? _db;

  /// Initialize and return the local SQLite database
  static Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'stitchhub_offline.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
    return _db!;
  }

  /// Create all local cache tables
  static Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_clients (
        id INTEGER PRIMARY KEY,
        name TEXT,
        phone TEXT,
        email TEXT,
        address TEXT,
        place_id INTEGER,
        place_name TEXT,
        notes TEXT,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_places (
        id INTEGER PRIMARY KEY,
        name TEXT,
        address TEXT,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_products (
        id INTEGER PRIMARY KEY,
        name TEXT,
        description TEXT,
        category TEXT,
        category_id INTEGER,
        images_json TEXT,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_orders (
        id INTEGER PRIMARY KEY,
        client_name TEXT,
        client_id INTEGER,
        status TEXT,
        priority TEXT,
        total_price REAL,
        due_date TEXT,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_categories (
        id INTEGER PRIMARY KEY,
        name TEXT,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_profile (
        id INTEGER PRIMARY KEY DEFAULT 1,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_stats (
        id INTEGER PRIMARY KEY DEFAULT 1,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_order_stats (
        id INTEGER PRIMARY KEY DEFAULT 1,
        data_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_changes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        action TEXT NOT NULL,
        data_json TEXT NOT NULL,
        endpoint TEXT,
        method TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  /// Check if the device can reach the server
  static Future<bool> isOnline() async {
    try {
      final response = await http.head(
        Uri.parse(ApiConfig.baseUrl),
        headers: {'ngrok-skip-browser-warning': 'true'},
      ).timeout(const Duration(seconds: 5));
      return response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  // --------------- CACHE WRITE METHODS ---------------

  static Future<void> cacheClients(List<dynamic> clients) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('cached_clients');
    for (final c in clients) {
      batch.insert('cached_clients', {
        'id': c['id'],
        'name': c['name'] ?? '',
        'phone': c['phone'] ?? '',
        'email': c['email'] ?? '',
        'address': c['address'] ?? '',
        'place_id': c['place_id'],
        'place_name': c['place_name'] ?? '',
        'notes': c['notes'] ?? '',
        'data_json': jsonEncode(c),
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> cachePlaces(List<dynamic> places) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('cached_places');
    for (final pl in places) {
      batch.insert('cached_places', {
        'id': pl['id'],
        'name': pl['name'] ?? '',
        'address': pl['address'] ?? '',
        'data_json': jsonEncode(pl),
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> cacheProducts(List<dynamic> products) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('cached_products');
    for (final pr in products) {
      batch.insert('cached_products', {
        'id': pr['id'],
        'name': pr['name'] ?? '',
        'description': pr['description'] ?? '',
        'category': pr['category'] ?? pr['category_name'] ?? '',
        'category_id': pr['category_id'],
        'images_json': jsonEncode(pr['images'] ?? []),
        'data_json': jsonEncode(pr),
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> cacheOrders(List<dynamic> orders) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('cached_orders');
    for (final o in orders) {
      batch.insert('cached_orders', {
        'id': o['id'],
        'client_name': o['client_name'] ?? '',
        'client_id': o['client_id'],
        'status': o['status'] ?? '',
        'priority': o['priority'] ?? '',
        'total_price': o['total_price'] != null ? (o['total_price'] as num).toDouble() : 0.0,
        'due_date': o['due_date'] ?? '',
        'data_json': jsonEncode(o),
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> cacheCategories(List<dynamic> categories) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('cached_categories');
    for (final c in categories) {
      batch.insert('cached_categories', {
        'id': c['id'],
        'name': c['name'] ?? '',
        'data_json': jsonEncode(c),
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> cacheProfile(Map<String, dynamic> profile) async {
    final db = await database;
    await db.insert('cached_profile', {
      'id': 1,
      'data_json': jsonEncode(profile),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> cacheStats(Map<String, dynamic> stats) async {
    final db = await database;
    await db.insert('cached_stats', {
      'id': 1,
      'data_json': jsonEncode(stats),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> cacheOrderStats(Map<String, dynamic> stats) async {
    final db = await database;
    await db.insert('cached_order_stats', {
      'id': 1,
      'data_json': jsonEncode(stats),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --------------- CACHE READ METHODS ---------------

  static Future<List<Map<String, dynamic>>> getCachedClients({String? search}) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      final rows = await db.query('cached_clients',
          where: 'name LIKE ? OR phone LIKE ? OR email LIKE ?',
          whereArgs: ['%$search%', '%$search%', '%$search%']);
      return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
    }
    final rows = await db.query('cached_clients');
    return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getCachedPlaces({String? search}) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      final rows = await db.query('cached_places',
          where: 'name LIKE ? OR address LIKE ?',
          whereArgs: ['%$search%', '%$search%']);
      return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
    }
    final rows = await db.query('cached_places');
    return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getCachedProducts({String? category, String? search}) async {
    final db = await database;
    String? where;
    List<dynamic> whereArgs = [];

    if (category != null && category.isNotEmpty) {
      where = 'category = ?';
      whereArgs.add(category);
    }
    if (search != null && search.isNotEmpty) {
      final searchClause = '(name LIKE ? OR description LIKE ?)';
      where = where != null ? '$where AND $searchClause' : searchClause;
      whereArgs.addAll(['%$search%', '%$search%']);
    }

    final rows = await db.query('cached_products', where: where, whereArgs: whereArgs.isNotEmpty ? whereArgs : null);
    return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getCachedOrders({String? status}) async {
    final db = await database;
    if (status != null && status.isNotEmpty) {
      final rows = await db.query('cached_orders', where: 'status = ?', whereArgs: [status]);
      return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
    }
    final rows = await db.query('cached_orders');
    return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getCachedCategories() async {
    final db = await database;
    final rows = await db.query('cached_categories');
    return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
  }

  static Future<Map<String, dynamic>?> getCachedProfile() async {
    final db = await database;
    final rows = await db.query('cached_profile', where: 'id = 1');
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['data_json'] as String) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>?> getCachedStats() async {
    final db = await database;
    final rows = await db.query('cached_stats', where: 'id = 1');
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['data_json'] as String) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>?> getCachedOrderStats() async {
    final db = await database;
    final rows = await db.query('cached_order_stats', where: 'id = 1');
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['data_json'] as String) as Map<String, dynamic>;
  }

  // --------------- PENDING CHANGES ---------------

  /// Queue an offline change for later sync
  static Future<void> queueChange({
    required String type,
    required String action,
    required Map<String, dynamic> data,
    required String endpoint,
    required String method,
  }) async {
    final db = await database;
    await db.insert('pending_changes', {
      'type': type,
      'action': action,
      'data_json': jsonEncode(data),
      'endpoint': endpoint,
      'method': method,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Get count of pending changes
  static Future<int> getPendingChangesCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM pending_changes');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Get all pending changes
  static Future<List<Map<String, dynamic>>> getPendingChanges() async {
    final db = await database;
    return db.query('pending_changes', orderBy: 'id ASC');
  }

  /// Sync all pending changes to the server. Returns number of successfully synced items.
  static Future<int> syncPendingChanges() async {
    final online = await isOnline();
    if (!online) return 0;

    final db = await database;
    final rows = await db.query('pending_changes', orderBy: 'id ASC');
    if (rows.isEmpty) return 0;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    int synced = 0;
    for (final row in rows) {
      try {
        final method = row['method'] as String;
        final endpoint = row['endpoint'] as String;
        final dataJson = row['data_json'] as String;
        final uri = Uri.parse('${ApiConfig.baseUrl}$endpoint');

        final headers = <String, String>{
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        };
        if (token != null) headers['Authorization'] = 'Bearer $token';

        http.Response response;
        switch (method.toUpperCase()) {
          case 'POST':
            response = await http.post(uri, headers: headers, body: dataJson)
                .timeout(const Duration(seconds: 10));
            break;
          case 'PUT':
            response = await http.put(uri, headers: headers, body: dataJson)
                .timeout(const Duration(seconds: 10));
            break;
          case 'DELETE':
            response = await http.delete(uri, headers: headers)
                .timeout(const Duration(seconds: 10));
            break;
          default:
            continue;
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          await db.delete('pending_changes', where: 'id = ?', whereArgs: [row['id']]);
          synced++;
        } else {
          // Server rejected the change - remove it to avoid blocking the queue
          // (e.g. resource already deleted, duplicate, etc.)
          if (response.statusCode == 404 || response.statusCode == 409) {
            await db.delete('pending_changes', where: 'id = ?', whereArgs: [row['id']]);
            synced++;
          } else {
            break; // Stop on other server errors
          }
        }
      } catch (_) {
        // Network error - stop syncing to maintain order
        break;
      }
    }
    return synced;
  }
}
