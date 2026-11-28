import 'dart:async';

import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../models/service_with_vehicle.dart';
import '../repositories/service_repository.dart';
import '../repositories/vehicle_repository.dart';

/// Provider for the History (Riwayat) feature.
///
/// Independent per Section 7 — uses repositories directly.
/// Shows all service records with expandable detail, filter, export.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider({
    required ServiceRepository serviceRepository,
    required VehicleRepository vehicleRepository,
  })  : _serviceRepo = serviceRepository,
        _vehicleRepo = vehicleRepository {
    _initStreams();
  }

  final ServiceRepository _serviceRepo;
  final VehicleRepository _vehicleRepo;

  // ── State ──────────────────────────────────────────────────────

  List<ServiceWithVehicle> _allServices = const [];
  List<Vehicle> _vehicles = const [];
  bool _isLoading = true;

  // Filters
  int? _vehicleIdFilter;
  DateTime? _fromDate;
  DateTime? _toDate;
  String _searchQuery = '';

  // Expanded rows (by service ID)
  final Set<int> _expandedIds = {};

  // Items cache (service ID → items)
  final Map<int, List<ServiceItem>> _itemsCache = {};

  // ── Getters ────────────────────────────────────────────────────

  List<Vehicle> get vehicles => _vehicles;
  bool get isLoading => _isLoading;
  int? get vehicleIdFilter => _vehicleIdFilter;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;
  String get searchQuery => _searchQuery;
  bool get hasFilters =>
      _vehicleIdFilter != null ||
      _fromDate != null ||
      _toDate != null ||
      _searchQuery.isNotEmpty;

  bool isExpanded(int serviceId) => _expandedIds.contains(serviceId);
  List<ServiceItem>? getItems(int serviceId) => _itemsCache[serviceId];

  /// Filtered service list.
  List<ServiceWithVehicle> get filteredServices {
    var result = _allServices.toList();

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((s) {
        return s.plateNumber.toLowerCase().contains(q) ||
            (s.service.mechanic?.toLowerCase().contains(q) ?? false) ||
            (s.service.notes?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    if (_vehicleIdFilter != null) {
      result = result
          .where((s) => s.service.vehicleId == _vehicleIdFilter)
          .toList();
    }
    if (_fromDate != null) {
      result = result
          .where((s) => !s.service.serviceDate.isBefore(_fromDate!))
          .toList();
    }
    if (_toDate != null) {
      result = result
          .where((s) => !s.service.serviceDate.isAfter(_toDate!))
          .toList();
    }

    return result;
  }

  int get totalFiltered => filteredServices.length;

  // ── Stream subscriptions ───────────────────────────────────────

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  void _initStreams() {
    _subscriptions.add(
      _serviceRepo.watchRecentWithVehicle(limit: 99999).listen((services) {
        _allServices = List.unmodifiable(services);
        _isLoading = false;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _vehicleRepo.watchAll().listen((vehicles) {
        _vehicles = List.unmodifiable(vehicles);
        notifyListeners();
      }),
    );
  }

  // ── Actions ────────────────────────────────────────────────────

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setVehicleFilter(int? vehicleId) {
    _vehicleIdFilter = vehicleId;
    notifyListeners();
  }

  void setDateRange(DateTime? from, DateTime? to) {
    _fromDate = from;
    _toDate = to;
    notifyListeners();
  }

  void clearFilters() {
    _vehicleIdFilter = null;
    _fromDate = null;
    _toDate = null;
    _searchQuery = '';
    notifyListeners();
  }

  /// Toggle expand/collapse for a service row.
  /// Loads items on first expand.
  Future<void> toggleExpanded(int serviceId) async {
    if (_expandedIds.contains(serviceId)) {
      _expandedIds.remove(serviceId);
    } else {
      _expandedIds.add(serviceId);
      // Load items if not cached
      if (!_itemsCache.containsKey(serviceId)) {
        final items = await _serviceRepo.getItemsByServiceId(serviceId);
        _itemsCache[serviceId] = items;
      }
    }
    notifyListeners();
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
