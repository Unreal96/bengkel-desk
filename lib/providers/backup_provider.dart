import 'package:flutter/foundation.dart';

import '../repositories/backup_repository.dart';

/// Provider for the Backup & Restore feature.
///
/// Independent per Section 7 — uses BackupRepository directly.
class BackupProvider extends ChangeNotifier {
  BackupProvider({required BackupRepository backupRepository})
      : _backupRepo = backupRepository {
    loadBackups();
  }

  final BackupRepository _backupRepo;

  // ── State ──────────────────────────────────────────────────────

  List<BackupInfo> _backups = const [];
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _errorMessage;
  String? _successMessage;

  // ── Getters ────────────────────────────────────────────────────

  List<BackupInfo> get backups => _backups;
  bool get isLoading => _isLoading;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  // ── Actions ────────────────────────────────────────────────────

  /// Load backup file list.
  Future<void> loadBackups() async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      _backups = List.unmodifiable(await _backupRepo.listBackups());
    } catch (e) {
      _errorMessage = 'Gagal memuat daftar backup: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Create a new backup.
  Future<bool> createBackup() async {
    _isProcessing = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final path = await _backupRepo.createBackup();
      final fileName = path.split('\\').last.split('/').last;
      _successMessage = 'Backup berhasil dibuat: $fileName';
      await loadBackups();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal membuat backup: $e';
      _isProcessing = false;
      notifyListeners();
      return false;
    }
  }

  /// Restore from a backup file.
  Future<bool> restoreBackup(String backupPath) async {
    _isProcessing = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      await _backupRepo.restoreFromBackup(backupPath);
      final fileName = backupPath.split('\\').last.split('/').last;
      _successMessage =
          'Database berhasil di-restore dari: $fileName';
      _isProcessing = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal me-restore backup: $e';
      _isProcessing = false;
      notifyListeners();
      return false;
    }
  }

  /// Delete a backup file.
  Future<bool> deleteBackup(String backupPath) async {
    _errorMessage = null;
    _successMessage = null;

    try {
      await _backupRepo.deleteBackup(backupPath);
      _successMessage = 'Backup berhasil dihapus.';
      await loadBackups();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus backup: $e';
      notifyListeners();
      return false;
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
