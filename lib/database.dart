// STAGE 4: local SQLite database + Android Keystore (flutter_secure_storage).
// Replaces the Stage 2 in-memory AppDatabase so data survives app restarts.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'models.dart';

/// Single database handle used by all screens. Set once in main().
late AppDatabase db;

class AppDatabase {
  AppDatabase._(this._db, this._keystore);

  final Database _db;
  final FlutterSecureStorage _keystore;

  static Future<AppDatabase> open({
    String? path,
    FlutterSecureStorage? keystore,
  }) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), 'style_ts.db');
    final database = await openDatabase(
      dbPath,
      version: 1,
      onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, _) async {
        await d.execute('''
          CREATE TABLE users (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            email      TEXT NOT NULL UNIQUE,
            salt       TEXT NOT NULL,
            pass_hash  TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await d.execute('''
          CREATE TABLE outfits (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id    INTEGER NOT NULL,
            category   TEXT NOT NULL,
            title      TEXT NOT NULL,
            notes      TEXT NOT NULL DEFAULT '',
            image      BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
        await d.execute(
          'CREATE INDEX idx_outfits_user ON outfits(user_id, created_at DESC)',
        );
      },
    );
    return AppDatabase._(database, keystore ?? const FlutterSecureStorage());
  }

  Future<void> close() => _db.close();

  // ---- Password hashing (SHA-256 + 16-byte random salt) ----
  static String _newSalt() {
    final rng = Random.secure();
    return base64UrlEncode(
      Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256))),
    );
  }

  static String _hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  // ---- Android Keystore (stores the user's chosen aesthetic) ----
  String _styleKey(int userId) => 'user_${userId}_aesthetic';

  Future<String?> _readAesthetic(int userId) =>
      _keystore.read(key: _styleKey(userId));

  Future<void> setAesthetic(int userId, String aestheticId) =>
      _keystore.write(key: _styleKey(userId), value: aestheticId);

  // ---- Users (Auth) ----
  Future<User> register(String rawEmail, String password) async {
    final email = rawEmail.trim().toLowerCase();
    if (!email.contains('@') || !email.contains('.')) {
      throw AuthException('Please enter a valid email.');
    }
    if (password.length < 6) {
      throw AuthException('Password must be at least 6 characters.');
    }
    final salt = _newSalt();
    try {
      final id = await _db.insert('users', {
        'email': email,
        'salt': salt,
        'pass_hash': _hash(salt, password),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      return User(id, email, null);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AuthException('That email already has an account.');
      }
      rethrow;
    }
  }

  Future<User> login(String rawEmail, String password) async {
    final email = rawEmail.trim().toLowerCase();
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw AuthException('No account found for that email.');
    }
    final r = rows.first;
    if (_hash(r['salt'] as String, password) != r['pass_hash']) {
      throw AuthException('Wrong password.');
    }
    final id = r['id'] as int;
    return User(id, email, await _readAesthetic(id));
  }

  // ---- Outfits (Wardrobe CRUD with BLOB images) ----
  Future<List<Outfit>> outfits(int userId, {String? category}) async {
    final rows = await _db.query(
      'outfits',
      where: category == null ? 'user_id = ?' : 'user_id = ? AND category = ?',
      whereArgs: category == null ? [userId] : [userId, category],
      orderBy: 'created_at DESC',
    );
    return rows.map(_rowToOutfit).toList();
  }

  Future<Outfit> addOutfit({
    required int userId,
    required String category,
    required String title,
    String notes = '',
    required Uint8List image,
  }) async {
    final clean = title.trim().isEmpty ? 'Untitled outfit' : title.trim();
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.insert('outfits', {
      'user_id': userId,
      'category': category,
      'title': clean,
      'notes': notes.trim(),
      'image': image,
      'created_at': now,
    });
    return Outfit(
      id: id,
      userId: userId,
      category: category,
      title: clean,
      notes: notes.trim(),
      image: image,
      createdAt: DateTime.fromMillisecondsSinceEpoch(now).toIso8601String(),
    );
  }

  Future<void> deleteOutfit(int userId, int outfitId) => _db.delete(
    'outfits',
    where: 'id = ? AND user_id = ?',
    whereArgs: [outfitId, userId],
  );

  static Outfit _rowToOutfit(Map<String, Object?> r) => Outfit(
    id: r['id'] as int,
    userId: r['user_id'] as int,
    category: r['category'] as String,
    title: r['title'] as String,
    notes: r['notes'] as String,
    image: r['image'] as Uint8List,
    createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int)
        .toIso8601String(),
  );
}