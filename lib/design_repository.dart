import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'design_record.dart';

/// Data-access layer for [DesignRecord]s. Keeps SQLite/platform concerns out
/// of the UI. Relies on [databaseFactory] already being configured by
/// `TaskRepository.init()` at app startup.
class DesignRepository {
  /// [dbPath] overrides where the database lives; mainly for tests, which
  /// pass [inMemoryDatabasePath] to avoid touching the real on-disk database.
  DesignRepository({String? dbPath}) : _overridePath = dbPath;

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
          'CREATE TABLE design_records('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'contractor_name TEXT NOT NULL, '
          'contractor_furigana TEXT NOT NULL, '
          'contractor_type TEXT NOT NULL, '
          'employer TEXT NOT NULL, '
          'insured_name TEXT NOT NULL, '
          'insured_furigana TEXT NOT NULL, '
          'insured_gender TEXT NOT NULL, '
          'insured_dob TEXT NOT NULL, '
          'occupation_code TEXT NOT NULL, '
          'contract_date TEXT NOT NULL, '
          'business_insurance_rider INTEGER NOT NULL, '
          'annuity_rider TEXT NOT NULL, '
          'cci_handling INTEGER NOT NULL, '
          'payment_method TEXT NOT NULL, '
          'prepayment_method TEXT NOT NULL, '
          'products_json TEXT NOT NULL)',
        ),
      ),
    );
  }

  Future<String> _defaultDbPath() async {
    if (kIsWeb) return 'design_records.db';
    final appDir = Directory(
      p.join(Platform.environment['HOME']!, '.sqlite_desktop_app'),
    );
    await appDir.create(recursive: true);
    return p.join(appDir.path, 'design_records.db');
  }

  Future<List<DesignRecord>> getAll() async {
    final db = await _database;
    final rows = await db.query('design_records', orderBy: 'id DESC');
    return rows.map(DesignRecord.fromMap).toList();
  }

  Future<DesignRecord> add(DesignRecord record) async {
    final db = await _database;
    final id = await db.insert('design_records', record.toMap()..remove('id'));
    return DesignRecord(
      id: id,
      contractorName: record.contractorName,
      contractorFurigana: record.contractorFurigana,
      contractorType: record.contractorType,
      employer: record.employer,
      insuredName: record.insuredName,
      insuredFurigana: record.insuredFurigana,
      insuredGender: record.insuredGender,
      insuredDob: record.insuredDob,
      occupationCode: record.occupationCode,
      contractDate: record.contractDate,
      businessInsuranceRider: record.businessInsuranceRider,
      annuityRider: record.annuityRider,
      cciHandling: record.cciHandling,
      paymentMethod: record.paymentMethod,
      prepaymentMethod: record.prepaymentMethod,
      products: record.products,
    );
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('design_records', where: 'id = ?', whereArgs: [id]);
  }
}
