import 'package:sqflite/sqflite.dart';
import 'database_constants.dart';
import 'database_migrations.dart';

/// A testable database service that allows injection of custom database paths.
///
/// Unlike [DatabaseService], this is not a singleton and accepts constructor
/// parameters for testing with in-memory databases.
class TestableDatabaseService {
  final String? _databasePath;
  Database? _database;

  /// Creates a testable database service.
  ///
  /// If [_databasePath] is null, uses in-memory database (':memory:').
  /// Pass a file path for persistent storage.
  TestableDatabaseService({this._databasePath});

  /// Factory constructor for in-memory testing.
  factory TestableDatabaseService.inMemory() {
    return TestableDatabaseService(databasePath: inMemoryDatabasePath);
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = _databasePath ?? inMemoryDatabasePath;

    return await openDatabase(
      path,
      version: DbConstants.dbVersion,
      onCreate: DatabaseMigrations.onCreate,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// Get record counts by sync status
  Future<Map<String, int>> getRecordCounts() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT sync_status, COUNT(*) as count 
      FROM ${DbConstants.growerRegistrations} 
      GROUP BY sync_status
    ''');

    return {
      for (final row in result)
        row['sync_status'] as String: row['count'] as int,
    };
  }
}
