import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../core/constants/app_constants.dart';
import '../repositories/export_repository.dart';
import '../repositories/service_repository.dart';
import '../repositories/vehicle_repository.dart';

/// Provider for the Settings feature.
///
/// Independent per Section 7 — uses repositories directly.
/// Provides DB stats, CSV export, and data folder access.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    required VehicleRepository vehicleRepository,
    required ServiceRepository serviceRepository,
    required ExportRepository exportRepository,
  })  : _vehicleRepo = vehicleRepository,
        _serviceRepo = serviceRepository,
        _exportRepo = exportRepository {
    _loadStats();
  }

  final VehicleRepository _vehicleRepo;
  final ServiceRepository _serviceRepo;
  final ExportRepository _exportRepo;

  // ── State ──────────────────────────────────────────────────────

  int _vehicleCount = 0;
  int _serviceCount = 0;
  bool _isExporting = false;
  String? _errorMessage;
  String? _successMessage;

  // ── Getters ────────────────────────────────────────────────────

  int get vehicleCount => _vehicleCount;
  int get serviceCount => _serviceCount;
  bool get isExporting => _isExporting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  String get dataFolderPath {
    final appDir = p.dirname(Platform.resolvedExecutable);
    return p.join(appDir, AppConstants.dbFolder);
  }

  String get exportFolderPath {
    final appDir = p.dirname(Platform.resolvedExecutable);
    return p.join(appDir, AppConstants.exportFolder);
  }

  // ── Actions ────────────────────────────────────────────────────

  Future<void> _loadStats() async {
    _vehicleCount = await _vehicleRepo.getCount();
    _serviceCount = await _serviceRepo.getCount();
    notifyListeners();
  }

  Future<void> refreshStats() async {
    await _loadStats();
  }

  /// Export all tables to CSV.
  Future<bool> exportAllCsv() async {
    _isExporting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final paths = <String>[];
      paths.add(await _exportRepo.exportVehicles());
      paths.add(await _exportRepo.exportServices());
      paths.add(await _exportRepo.exportServiceItems());
      final fileNames =
          paths.map((p) => p.split('\\').last.split('/').last).join(', ');
      _successMessage = 'Export CSV berhasil: $fileNames';
      _isExporting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal export CSV: $e';
      _isExporting = false;
      notifyListeners();
      return false;
    }
  }

  /// Open the data folder in file explorer.
  Future<void> openDataFolder() async {
    try {
      final dir = Directory(dataFolderPath);
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      await Process.run('explorer', [dir.path]);
    } catch (e) {
      _errorMessage = 'Gagal membuka folder: $e';
      notifyListeners();
    }
  }

  /// Open the exports folder in file explorer.
  Future<void> openExportFolder() async {
    try {
      final dir = Directory(exportFolderPath);
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      await Process.run('explorer', [dir.path]);
    } catch (e) {
      _errorMessage = 'Gagal membuka folder export: $e';
      notifyListeners();
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
