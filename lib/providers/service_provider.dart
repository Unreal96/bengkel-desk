import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../models/service_with_vehicle.dart';
import '../repositories/service_repository.dart';
import '../repositories/vehicle_repository.dart';

/// Provider for the Service feature (CRUD + items).
///
/// Independent per Section 7 — uses repositories directly.
class ServiceProvider extends ChangeNotifier {
  ServiceProvider({
    required ServiceRepository serviceRepository,
    required VehicleRepository vehicleRepository,
  })  : _serviceRepo = serviceRepository,
        _vehicleRepo = vehicleRepository {
    _initStreams();
  }

  final ServiceRepository _serviceRepo;
  final VehicleRepository _vehicleRepo;

  // ── State ──────────────────────────────────────────────────────

  List<ServiceWithVehicle> _services = const [];
  List<Vehicle> _vehicles = const [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentPage = 1;
  int _totalCount = 0;

  // Filters
  int? _vehicleIdFilter;
  DateTime? _fromDateFilter;
  DateTime? _toDateFilter;

  // ── Getters ────────────────────────────────────────────────────

  List<ServiceWithVehicle> get services => _services;
  List<Vehicle> get vehicles => _vehicles;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  int get pageSize => AppConstants.paginationPageSize;
  int get totalPages => (_totalCount / pageSize).ceil().clamp(1, 999999);
  int? get vehicleIdFilter => _vehicleIdFilter;
  DateTime? get fromDateFilter => _fromDateFilter;
  DateTime? get toDateFilter => _toDateFilter;

  // ── Stream subscriptions ───────────────────────────────────────

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  void _initStreams() {
    // Watch all services with vehicle join
    _subscriptions.add(
      _serviceRepo.watchRecentWithVehicle(limit: 9999).listen((services) {
        _services = List.unmodifiable(services);
        _totalCount = services.length;
        _isLoading = false;
        notifyListeners();
      }),
    );

    // Watch vehicles for dropdown
    _subscriptions.add(
      _vehicleRepo.watchAll().listen((vehicles) {
        _vehicles = List.unmodifiable(vehicles);
        notifyListeners();
      }),
    );
  }

  // ── Filters ────────────────────────────────────────────────────

  void setVehicleFilter(int? vehicleId) {
    _vehicleIdFilter = vehicleId;
    _currentPage = 1;
    notifyListeners();
  }

  void setDateFilter({DateTime? from, DateTime? to}) {
    _fromDateFilter = from;
    _toDateFilter = to;
    _currentPage = 1;
    notifyListeners();
  }

  void clearFilters() {
    _vehicleIdFilter = null;
    _fromDateFilter = null;
    _toDateFilter = null;
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int page) {
    _currentPage = page;
    notifyListeners();
  }

  /// Get filtered and paginated services.
  List<ServiceWithVehicle> get filteredServices {
    var filtered = _services.toList();

    if (_vehicleIdFilter != null) {
      filtered = filtered
          .where((s) => s.service.vehicleId == _vehicleIdFilter)
          .toList();
    }
    if (_fromDateFilter != null) {
      filtered = filtered
          .where((s) => !s.service.serviceDate.isBefore(_fromDateFilter!))
          .toList();
    }
    if (_toDateFilter != null) {
      filtered = filtered
          .where((s) => !s.service.serviceDate.isAfter(_toDateFilter!))
          .toList();
    }

    _totalCount = filtered.length;

    final start = (_currentPage - 1) * pageSize;
    final end = start + pageSize;
    return filtered.sublist(
      start.clamp(0, filtered.length),
      end.clamp(0, filtered.length),
    );
  }

  // ── CRUD Operations ────────────────────────────────────────────

  /// Add a new service with items.
  Future<bool> addService({
    required ServicesCompanion service,
    required List<ServiceItemsCompanion> items,
  }) async {
    try {
      _errorMessage = null;
      await _serviceRepo.insertWithItems(service: service, items: items);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menambahkan servis: $e';
      notifyListeners();
      return false;
    }
  }

  /// Update a service with items.
  Future<bool> updateService({
    required Service service,
    required List<ServiceItemsCompanion> items,
  }) async {
    try {
      _errorMessage = null;
      await _serviceRepo.updateWithItems(service: service, items: items);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui servis: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a service and its items.
  Future<bool> deleteService(int serviceId) async {
    try {
      _errorMessage = null;
      await _serviceRepo.deleteWithItems(serviceId);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus servis: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get items for a service (for edit form).
  Future<List<ServiceItem>> getServiceItems(int serviceId) {
    return _serviceRepo.getItemsByServiceId(serviceId);
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    super.dispose();
  }
}
