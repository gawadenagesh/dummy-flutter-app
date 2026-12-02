import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart' as ffi_web;

import 'task.dart';

/// Data-access layer for [Task]s. Keeps SQLite/platform concerns out of the UI.
class TaskRepository {
  /// [dbPath] overrides where the database lives; mainly for tests, which
  /// pass [inMemoryDatabasePath] to avoid touching the real on-disk database.
  TaskRepository({String? dbPath}) : _overridePath = dbPath;

  final String? _overridePath;
  Database? _db;

  static Future<void> init() async {
    if (kIsWeb) {
      // The web worker variant fails to load reliably across browsers;
      // running on the main thread is simpler and fine for this app's
      // query volume.
      databaseFactory = ffi_web.databaseFactoryFfiWebNoWebWorker;
    } else {
      ffi.sqfliteFfiInit();
      databaseFactory = ffi.databaseFactoryFfi;
    }
  }

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbPath = _overridePath ?? await _defaultDbPath();

    return databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => db.execute(
          'CREATE TABLE tasks('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'title TEXT NOT NULL, '
          'done INTEGER NOT NULL DEFAULT 0)',
        ),
      ),
    );
  }

  Future<String> _defaultDbPath() async {
    if (kIsWeb) return 'tasks.db';
    final appDir = Directory(p.join(Platform.environment['HOME']!, '.sqlite_desktop_app'));
    await appDir.create(recursive: true);
    return p.join(appDir.path, 'tasks.db');
  }

  Future<List<Task>> getAll() async {
    final db = await _database;
    final rows = await db.query('tasks', orderBy: 'id DESC');
    return rows.map(Task.fromMap).toList();
  }

  Future<Task> add(String title) async {
    final db = await _database;
    final id = await db.insert('tasks', Task(title: title).toMap()..remove('id'));
    return Task(id: id, title: title);
  }

  Future<void> setDone(int id, bool done) async {
    final db = await _database;
    await db.update('tasks', {'done': done ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }
}
