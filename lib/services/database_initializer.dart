import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';

/// Handles database initialization, directory setup, and integrity checks.
///
/// This service is responsible for:
/// 1. Ensuring data directories exist (Section 4).
/// 2. Creating and configuring the AppDatabase instance.
/// 3. Running integrity check on startup (Section 4).
/// 4. Pre-migration backup (Section 3).
class DatabaseInitializer {
  DatabaseInitializer._();

  /// Initializes the database and returns a configured [AppDatabase] instance.
  ///
  /// Call this once at app startup, before any repository is used.
  static Future<AppDatabase> initialize() async {
    final appDir = _getAppDirectory();
    final dataPath = p.join(appDir, AppConstants.dbFolder);

    // 1. Ensure all data directories exist
    await _ensureDirectories(appDir);

    // 2. Check if pre-migration backup is needed
    final dbFile = File(p.join(dataPath, AppConstants.dbFileName));
    if (dbFile.existsSync()) {
      await _preMigrationBackup(appDir, dbFile);
    }

    // 3. Create database instance
    final database = AppDatabase(dataPath: dataPath);

    // 4. Run integrity check
    final isHealthy = await database.checkIntegrity();
    if (!isHealthy) {
      _logError('Database integrity check failed at startup.');
      // The UI layer will handle showing a dialog to the user
      // offering to restore from backup.
    }

    if (kDebugMode) {
      _logDebug('Database initialized at: $dataPath');
      _logDebug('Integrity check: ${isHealthy ? "OK" : "FAILED"}');
    }

    return database;
  }

  /// Returns the application's root directory.
  ///
  /// The database is stored relative to the application folder for portability.
  static String _getAppDirectory() {
    return p.dirname(Platform.resolvedExecutable);
  }

  /// Ensures all required data directories exist.
  ///
  /// Application data directories:
  /// - data/
  /// - data/backups/
  /// - data/exports/
  /// - data/logs/
  static Future<void> _ensureDirectories(String appDir) async {
    final directories = [
      AppConstants.dbFolder,
      AppConstants.backupFolder,
      AppConstants.exportFolder,
      AppConstants.logFolder,
    ];

    for (final dir in directories) {
      final fullPath = p.join(appDir, dir);
      final directory = Directory(fullPath);
      if (!directory.existsSync()) {
        await directory.create(recursive: true);
      }
    }
  }

  /// Creates a pre-migration backup before the database is opened.
  ///
  /// Before migration, create a backup at
  /// `data/backups/pre-migration-{timestamp}.db`.
  static Future<void> _preMigrationBackup(
    String appDir,
    File dbFile,
  ) async {
    try {
      final backupDir = p.join(appDir, AppConstants.backupFolder);
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final backupPath = p.join(
        backupDir,
        'pre-migration-$timestamp.db',
      );

      await dbFile.copy(backupPath);

      if (kDebugMode) {
        _logDebug('Pre-migration backup created: $backupPath');
      }
    } catch (e) {
      _logError('Failed to create pre-migration backup: $e');
    }
  }

  /// Returns the path to the data directory.
  static String getDataPath() {
    final appDir = _getAppDirectory();
    return p.join(appDir, AppConstants.dbFolder);
  }

  /// Returns the path to the backups directory.
  static String getBackupPath() {
    final appDir = _getAppDirectory();
    return p.join(appDir, AppConstants.backupFolder);
  }

  /// Returns the path to the exports directory.
  static String getExportPath() {
    final appDir = _getAppDirectory();
    return p.join(appDir, AppConstants.exportFolder);
  }

  /// Returns the path to the logs directory.
  static String getLogPath() {
    final appDir = _getAppDirectory();
    return p.join(appDir, AppConstants.logFolder);
  }

  static void _logDebug(String message) {
    if (kDebugMode) {
      debugPrint('[DatabaseInitializer] $message');
    }
  }

  static void _logError(String message) {
    debugPrint('[DatabaseInitializer ERROR] $message');
  }
}
