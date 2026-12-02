import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/logger.dart';
import 'database_constants.dart';
import 'database_migrations.dart';

/// Lifecycle service managing the local SQLite database connection and schema
/// migrations across app updates.
class AppDatabase extends GetxService {
  Database? _database;

  Database get database {
    final db = _database;
    if (db == null || !db.isOpen) {
      throw StateError('AppDatabase.init() must be called before use.');
    }
    return db;
  }

  Future<AppDatabase> init() async {
    if (_database != null && _database!.isOpen) {
      return this;
    }

    final databasesPath = await getDatabasesPath();
    final dbPath = p.join(databasesPath, DatabaseConstants.databaseName);

    _database = await openDatabase(
      dbPath,
      version: DatabaseConstants.databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await DatabaseMigrations.runCreate(db, version);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await DatabaseMigrations.runUpgrade(db, oldVersion, newVersion);
      },
    );

    AppLogger.info(
      'AppDatabase initialized (v${DatabaseConstants.databaseVersion})',
      tag: 'Database',
    );
    return this;
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
