import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../repositories/vehicle_repository.dart';

/// Provider for the Vehicle feature (CRUD + search + filter).
///
/// Independent per Section 7 — uses VehicleRepository directly.
class VehicleProvider extends ChangeNotifier {
  VehicleProvider({required VehicleRepository vehicleRepository})
      : _vehicleRepo = vehicleRepository {
    _initStream();
  }

  final VehicleRepository _vehicleRepo;

  // ── State ──────────────────────────────────────────────────────

  List<Vehicle> _vehicles = const [];
  List<Vehicle> _filteredVehicles = const [];
  Vehicle? _selectedVehicle;
  bool _isLoading = true;
  String _searchQuery = '';
  String? _brandFilter;
  String? _typeFilter;
  int _currentPage = 1;
  int _totalCount = 0;
  String? _errorMessage;

  // ── Getters ────────────────────────────────────────────────────

  List<Vehicle> get vehicles => _filteredVehicles;
  Vehicle? get selectedVehicle => _selectedVehicle;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String? get brandFilter => _brandFilter;
  String? get typeFilter => _typeFilter;
  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  int get pageSize => AppConstants.paginationPageSize;
  int get totalPages => (_totalCount / pageSize).ceil().clamp(1, 999999);
  String? get errorMessage => _errorMessage;

  /// Unique brands for filter dropdown.
  List<String> get availableBrands {
    final brands = _vehicles
        .where((v) => v.brand != null && v.brand!.isNotEmpty)
        .map((v) => v.brand!)
        .toSet()
        .toList();
    brands.sort();
    return brands;
  }

  /// Unique vehicle types for filter dropdown.
  List<String> get availableTypes {
    final types = _vehicles
        .where((v) => v.vehicleType != null && v.vehicleType!.isNotEmpty)
        .map((v) => v.vehicleType!)
        .toSet()
        .toList();
    types.sort();
    return types;
  }

  // ── Stream subscription ────────────────────────────────────────

  StreamSubscription<List<Vehicle>>? _vehiclesSub;

  void _initStream() {
    _vehiclesSub = _vehicleRepo.watchAll().listen((vehicles) {
      _vehicles = List.unmodifiable(vehicles);
      _applyFilters();
      _isLoading = false;
      notifyListeners();
    });
  }

  // ── Search & Filter ────────────────────────────────────────────

  void setSearchQuery(String query) {
    _searchQuery = query;
    _currentPage = 1;
    _applyFilters();
    notifyListeners();
  }

  void setBrandFilter(String? brand) {
    _brandFilter = brand;
    _currentPage = 1;
    _applyFilters();
    notifyListeners();
  }

  void setTypeFilter(String? type) {
    _typeFilter = type;
    _currentPage = 1;
    _applyFilters();
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _brandFilter = null;
    _typeFilter = null;
    _currentPage = 1;
    _applyFilters();
    notifyListeners();
  }

  void setPage(int page) {
    _currentPage = page;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    var filtered = _vehicles.toList();

    // Search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((v) {
        return v.plateNumber.toLowerCase().contains(query) ||
            (v.brand?.toLowerCase().contains(query) ?? false) ||
            (v.model?.toLowerCase().contains(query) ?? false) ||
            (v.ownerName?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    // Brand filter
    if (_brandFilter != null) {
      filtered = filtered.where((v) => v.brand == _brandFilter).toList();
    }

    // Type filter
    if (_typeFilter != null) {
      filtered = filtered.where((v) => v.vehicleType == _typeFilter).toList();
    }

    _totalCount = filtered.length;

    // Pagination
    final start = (_currentPage - 1) * pageSize;
    final end = start + pageSize;
    _filteredVehicles = List.unmodifiable(
      filtered.sublist(
        start.clamp(0, filtered.length),
        end.clamp(0, filtered.length),
      ),
    );
  }

  // ── CRUD Operations ────────────────────────────────────────────

  /// Select a vehicle for detail view.
  void selectVehicle(Vehicle vehicle) {
    _selectedVehicle = vehicle;
    notifyListeners();
  }

  void clearSelection() {
    _selectedVehicle = null;
    notifyListeners();
  }

  /// Add a new vehicle.
  Future<bool> addVehicle(VehiclesCompanion vehicle) async {
    try {
      _errorMessage = null;
      await _vehicleRepo.insert(vehicle);
      return true;
    } catch (e) {
      if (e.toString().contains('UNIQUE constraint failed')) {
        _errorMessage = 'Plat nomor sudah terdaftar.';
      } else {
        _errorMessage = 'Gagal menambahkan kendaraan: $e';
      }
      notifyListeners();
      return false;
    }
  }

  /// Update an existing vehicle.
  Future<bool> updateVehicle(Vehicle vehicle) async {
    try {
      _errorMessage = null;
      await _vehicleRepo.update(vehicle);
      // Update selected vehicle if it's the one being edited
      if (_selectedVehicle?.id == vehicle.id) {
        _selectedVehicle = vehicle;
      }
      notifyListeners();
      return true;
    } catch (e) {
      if (e.toString().contains('UNIQUE constraint failed')) {
        _errorMessage = 'Plat nomor sudah digunakan kendaraan lain.';
      } else {
        _errorMessage = 'Gagal memperbarui kendaraan: $e';
      }
      notifyListeners();
      return false;
    }
  }

  /// Delete a vehicle by ID.
  Future<bool> deleteVehicle(int id) async {
    try {
      _errorMessage = null;
      await _vehicleRepo.delete(id);
      if (_selectedVehicle?.id == id) {
        _selectedVehicle = null;
      }
      notifyListeners();
      return true;
    } catch (e) {
      if (e.toString().contains('FOREIGN KEY constraint failed')) {
        _errorMessage =
            'Kendaraan ini masih memiliki data servis. '
            'Hapus semua servis terlebih dahulu.';
      } else {
        _errorMessage = 'Gagal menghapus kendaraan: $e';
      }
      notifyListeners();
      return false;
    }
  }

  /// Refresh selected vehicle from DB.
  Future<void> refreshSelectedVehicle() async {
    if (_selectedVehicle == null) return;
    final updated = await _vehicleRepo.getById(_selectedVehicle!.id);
    _selectedVehicle = updated;
    notifyListeners();
  }

  @override
  void dispose() {
    _vehiclesSub?.cancel();
    super.dispose();
  }
}
