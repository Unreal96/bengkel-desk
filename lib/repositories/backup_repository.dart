import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';

/// Repository for backup and restore operations.
///
/// Backup and restore behavior:
/// - Backup: copy workshop.db to `data/backups/backup-{timestamp}.db`
/// - Each backup is a new file (never overwrites old backups).
/// - Restore: close DB → replace file → auto-restart app.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  /// Returns the backup directory path.
  String get _backupDir {
    final appDir = p.dirname(Platform.resolvedExecutable);
    return p.join(appDir, AppConstants.backupFolder);
  }

  /// Returns the database file path.
  String get _dbPath {
    final appDir = p.dirname(Platform.resolvedExecutable);
    return p.join(appDir, AppConstants.dbFolder, AppConstants.dbFileName);
  }

  /// Create a manual backup of the database.
  ///
  /// Returns the path to the created backup file.
  /// Backup filename: `backup-{yyyy-MM-dd_HH-mm-ss}.db`
  Future<String> createBackup() async {
    try {
      final dbFile = File(_dbPath);
      if (!dbFile.existsSync()) {
        throw Exception('Database file not found at: $_dbPath');
      }

      // Ensure backup directory exists
      final backupDirectory = Directory(_backupDir);
      if (!backupDirectory.existsSync()) {
        await backupDirectory.create(recursive: true);
      }

      // Generate backup filename with timestamp
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(
        DateTime.now(),
      );
      final backupPath = p.join(_backupDir, 'backup-$timestamp.db');

      // Copy database file
      await dbFile.copy(backupPath);

      if (kDebugMode) {
        debugPrint('[BackupRepository] Backup created: $backupPath');
      }

      return backupPath;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[BackupRepository ERROR] Backup failed: $e');
      }
      rethrow;
    }
  }

  /// List all available backup files, sorted by date (newest first).
  Future<List<BackupInfo>> listBackups() async {
    final backupDirectory = Directory(_backupDir);
    if (!backupDirectory.existsSync()) {
      return [];
    }

    final files = backupDirectory
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.db'))
        .toList();

    // Sort by modification date (newest first)
    files.sort((a, b) =>
        b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    return files.map((f) {
      final stat = f.statSync();
      return BackupInfo(
        fileName: p.basename(f.path),
        filePath: f.path,
        createdAt: stat.modified,
        sizeBytes: stat.size,
      );
    }).toList();
  }

  /// Restore the database from a backup file.
  ///
  /// Close the database before replacing its file, then restart the application.
  /// The caller (Provider/UI) is responsible for triggering app restart
  /// after this method completes.
  Future<void> restoreFromBackup(String backupFilePath) async {
    final backupFile = File(backupFilePath);
    if (!backupFile.existsSync()) {
      throw Exception('Backup file not found: $backupFilePath');
    }

    // 1. Close the current database connection
    await _db.close();

    // 2. Replace the database file with the backup
    final dbFile = File(_dbPath);
    if (dbFile.existsSync()) {
      await dbFile.delete();
    }
    await backupFile.copy(_dbPath);

    if (kDebugMode) {
      debugPrint(
          '[BackupRepository] Database restored from: $backupFilePath');
    }

    // 3. The caller must trigger app restart after this
  }

  /// Delete a specific backup file.
  Future<void> deleteBackup(String backupFilePath) async {
    final file = File(backupFilePath);
    if (file.existsSync()) {
      await file.delete();
    }
  }
}

/// Information about a backup file.
class BackupInfo {
  const BackupInfo({
    required this.fileName,
    required this.filePath,
    required this.createdAt,
    required this.sizeBytes,
  });

  final String fileName;
  final String filePath;
  final DateTime createdAt;
  final int sizeBytes;

  /// Formatted file size (e.g. "1.2 MB").
  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
