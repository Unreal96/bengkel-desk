import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;

import 'tables/vehicles_table.dart';
import 'tables/services_table.dart';
import 'tables/service_items_table.dart';

part 'app_database.g.dart';

/// Main application database using Drift + SQLite.
///
/// Architecture:
/// - No DAO layer — repositories access AppDatabase directly.
/// - PRAGMAs: foreign_keys = ON, journal_mode = WAL (Section 4).
/// - Schema version 2 with migration support.
@DriftDatabase(tables: [Vehicles, Services, ServiceItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase._({required QueryExecutor executor}) : super(executor);

  /// Factory: creates database at `[dataPath]/workshop.db`.
  ///
  /// Uses [driftDatabase] from drift_flutter for best performance
  /// with background isolate support.
  factory AppDatabase({required String dataPath}) {
    final dbFilePath = p.join(dataPath, 'workshop.db');

    return AppDatabase._(
      executor: driftDatabase(
        name: 'workshop',
        native: DriftNativeOptions(
          databasePath: () async => dbFilePath,
          setup: (db) {
            // Enable foreign key constraints and write-ahead logging.
            db.execute('PRAGMA foreign_keys = ON;');
            db.execute('PRAGMA journal_mode = WAL;');
          },
        ),
      ),
    );
  }

  /// For testing with a custom executor.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();

        // Create indexes required for common lookups.
        await _createIndexes(m);
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(vehicles, vehicles.engineNumber);
        }
      },
      beforeOpen: (details) async {
        // Verify foreign keys are enabled on every connection
        await customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }

  /// Creates indexes required for common lookups.
  Future<void> _createIndexes(Migrator m) async {
    // idx_vehicle_plate — search by plate_number
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_vehicle_plate '
      'ON vehicles (plate_number);',
    );
    // idx_vehicle_brand — search/filter by brand
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_vehicle_brand '
      'ON vehicles (brand);',
    );
    // idx_vehicle_model — search/filter by model
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_vehicle_model '
      'ON vehicles (model);',
    );
    // idx_service_date — sorting by service date
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_service_date '
      'ON services (service_date);',
    );
    // idx_service_vehicle — critical for per-vehicle history queries
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_service_vehicle '
      'ON services (vehicle_id);',
    );
  }

  /// Runs PRAGMA integrity_check and returns true if database is healthy.
  ///
  /// Called on startup to check for database corruption.
  Future<bool> checkIntegrity() async {
    try {
      final result = await customSelect('PRAGMA integrity_check;').get();
      if (result.isNotEmpty) {
        final status = result.first.read<String>('integrity_check');
        return status == 'ok';
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
