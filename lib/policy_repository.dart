import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'policy_record.dart';

/// Data-access layer for [PolicyRecord]s. Keeps SQLite/platform concerns out
/// of the UI. Relies on [databaseFactory] already being configured by
/// `TaskRepository.init()` at app startup.
class PolicyRepository {
  /// [dbPath] overrides where the database lives; mainly for tests, which
  /// pass [inMemoryDatabasePath] to avoid touching the real on-disk database.
  PolicyRepository({String? dbPath}) : _overridePath = dbPath;

  final String? _overridePath;
  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbPath = _overridePath ?? await _defaultDbPath();

    return databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => db.execute(
          'CREATE TABLE policy_records('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'policy_number TEXT NOT NULL, '
          'holder_name TEXT NOT NULL, '
          'holder_email TEXT NOT NULL, '
          'holder_phone TEXT NOT NULL, '
          'holder_address TEXT NOT NULL, '
          'holder_dob TEXT NOT NULL, '
          'insured_name TEXT NOT NULL, '
          'insured_relationship TEXT NOT NULL, '
          'insured_dob TEXT NOT NULL, '
          'insured_gender TEXT NOT NULL)',
        ),
      ),
    );
  }

  Future<String> _defaultDbPath() async {
    if (kIsWeb) return 'policy_records.db';
    final appDir = Directory(p.join(Platform.environment['HOME']!, '.sqlite_desktop_app'));
    await appDir.create(recursive: true);
    return p.join(appDir.path, 'policy_records.db');
  }

  Future<List<PolicyRecord>> getAll() async {
    final db = await _database;
    final rows = await db.query('policy_records', orderBy: 'id DESC');
    return rows.map(PolicyRecord.fromMap).toList();
  }

  Future<PolicyRecord> add(PolicyRecord record) async {
    final db = await _database;
    final id = await db.insert('policy_records', record.toMap()..remove('id'));
    return PolicyRecord(
      id: id,
      policyNumber: record.policyNumber,
      holderName: record.holderName,
      holderEmail: record.holderEmail,
      holderPhone: record.holderPhone,
      holderAddress: record.holderAddress,
      holderDob: record.holderDob,
      insuredName: record.insuredName,
      insuredRelationship: record.insuredRelationship,
      insuredDob: record.insuredDob,
      insuredGender: record.insuredGender,
    );
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('policy_records', where: 'id = ?', whereArgs: [id]);
  }
}
