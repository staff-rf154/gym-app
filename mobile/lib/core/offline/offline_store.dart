import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class CachedResponse {
  const CachedResponse({required this.statusCode, required this.data});

  final int statusCode;
  final dynamic data;
}

class PendingRequest {
  const PendingRequest({
    required this.id,
    required this.method,
    required this.path,
    required this.query,
    required this.body,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String method;
  final String path;
  final Map<String, dynamic>? query;
  final dynamic body;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;
}

class OfflineStore {
  OfflineStore([this._factory]);

  static const _databaseName = 'gym_offline.db';
  static const _databaseVersion = 1;

  final DatabaseFactory? _factory;
  final ValueNotifier<bool> isOffline = ValueNotifier<bool>(false);
  final ValueNotifier<int> pendingChanges = ValueNotifier<int>(0);

  Database? _database;

  Future<void> init() async {
    await database;
    await refreshPendingCount();
  }

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) {
      return existing;
    }

    final factory = _factory ?? databaseFactory;
    final path = p.join(await factory.getDatabasesPath(), _databaseName);
    _database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE cached_responses (
              cache_key TEXT PRIMARY KEY,
              status_code INTEGER NOT NULL,
              body TEXT NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE pending_requests (
              id TEXT PRIMARY KEY,
              method TEXT NOT NULL,
              path TEXT NOT NULL,
              query TEXT,
              body TEXT,
              created_at INTEGER NOT NULL,
              attempts INTEGER NOT NULL DEFAULT 0,
              last_error TEXT
            )
          ''');
          await db.execute(
            'CREATE INDEX pending_requests_created_at_idx '
            'ON pending_requests(created_at)',
          );
        },
      ),
    );

    return _database!;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  void setOffline(bool value) {
    isOffline.value = value;
  }

  Future<CachedResponse?> readCache(
    String key, {
    Duration maxAge = const Duration(days: 7),
  }) async {
    final db = await database;
    final rows = await db.query(
      'cached_responses',
      where: 'cache_key = ? AND created_at >= ?',
      whereArgs: [
        key,
        DateTime.now().subtract(maxAge).millisecondsSinceEpoch,
      ],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return CachedResponse(
      statusCode: rows.first['status_code']! as int,
      data: _decode(rows.first['body'] as String),
    );
  }

  Future<void> writeCache(
    String key,
    int statusCode,
    dynamic data,
  ) async {
    final encoded = _encode(data);
    if (encoded == null) {
      return;
    }

    final db = await database;
    await db.insert('cached_responses', {
      'cache_key': key,
      'status_code': statusCode,
      'body': encoded,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearCache() async {
    final db = await database;
    await db.delete('cached_responses');
  }

  Future<void> enqueue({
    required String method,
    required String path,
    Map<String, dynamic>? query,
    dynamic body,
  }) async {
    final encodedBody = _encode(body);
    if (body != null && encodedBody == null) {
      return;
    }

    final db = await database;
    await db.insert('pending_requests', {
      'id': _newId(),
      'method': method,
      'path': path,
      'query': _encode(query),
      'body': encodedBody,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    await refreshPendingCount();
  }

  Future<List<PendingRequest>> pending() async {
    final db = await database;
    final rows = await db.query(
      'pending_requests',
      orderBy: 'created_at ASC',
    );

    return rows.map(_pendingFromRow).toList();
  }

  Future<void> deletePending(String id) async {
    final db = await database;
    await db.delete('pending_requests', where: 'id = ?', whereArgs: [id]);
    await refreshPendingCount();
  }

  Future<void> clearPending() async {
    final db = await database;
    await db.delete('pending_requests');
    await refreshPendingCount();
  }

  Future<void> markAttempt(String id, String error) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE pending_requests SET attempts = attempts + 1, '
      'last_error = ? WHERE id = ?',
      [error, id],
    );
    await refreshPendingCount();
  }

  Future<int> refreshPendingCount() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM pending_requests',
    );
    final count = (rows.first['count'] as int?) ?? 0;
    pendingChanges.value = count;
    return count;
  }

  PendingRequest _pendingFromRow(Map<String, Object?> row) {
    final queryRaw = row['query'] as String?;
    final bodyRaw = row['body'] as String?;

    return PendingRequest(
      id: row['id']! as String,
      method: row['method']! as String,
      path: row['path']! as String,
      query: queryRaw == null || queryRaw.isEmpty
          ? null
          : Map<String, dynamic>.from(_decode(queryRaw) as Map),
      body: bodyRaw == null ? null : _decode(bodyRaw),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
      ),
      attempts: (row['attempts'] as int?) ?? 0,
      lastError: row['last_error'] as String?,
    );
  }

  String _newId() {
    final random = Random();
    return '${DateTime.now().microsecondsSinceEpoch}-'
        '${random.nextInt(1 << 32).toRadixString(16)}';
  }

  String? _encode(dynamic value) {
    if (value == null) {
      return null;
    }

    try {
      return jsonEncode(value);
    } catch (_) {
      return null;
    }
  }

  dynamic _decode(String value) {
    if (value.isEmpty) {
      return null;
    }

    return jsonDecode(value);
  }
}
