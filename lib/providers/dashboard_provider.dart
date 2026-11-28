import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/service_with_vehicle.dart';
import '../repositories/service_repository.dart';
import '../repositories/vehicle_repository.dart';

/// Provider for the Dashboard feature.
///
/// This provider is independent from providers in other features.
/// Gets data through repositories directly, NOT via other providers.
///
/// Uses StreamSubscription for reactive data (Section 0 Revision Log #4).
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({
    required VehicleRepository vehicleRepository,
    required ServiceRepository serviceRepository,
  })  : _vehicleRepo = vehicleRepository,
        _serviceRepo = serviceRepository {
    _initStreams();
  }

  final VehicleRepository _vehicleRepo;
  final ServiceRepository _serviceRepo;

  // ── State (immutable — new instances before notifyListeners) ────

  int _vehicleCount = 0;
  int _serviceCount = 0;
  int _monthlyServiceCount = 0;
  double _totalRevenue = 0;
  List<ServiceWithVehicle> _recentServices = const [];
  bool _isLoading = true;

  // ── Getters ────────────────────────────────────────────────────

  int get vehicleCount => _vehicleCount;
  int get serviceCount => _serviceCount;
  int get monthlyServiceCount => _monthlyServiceCount;
  double get totalRevenue => _totalRevenue;
  List<ServiceWithVehicle> get recentServices => _recentServices;
  bool get isLoading => _isLoading;

  /// Formatted total revenue with Indonesian Rupiah format.
  String get formattedRevenue {
    final value = _totalRevenue.toInt();
    final formatted = value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
        );
    return 'Rp $formatted';
  }

  // ── Stream subscriptions ───────────────────────────────────────

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  void _initStreams() {
    // Vehicle count
    _subscriptions.add(
      _vehicleRepo.watchCount().listen((count) {
        _vehicleCount = count;
        _checkLoadingDone();
        notifyListeners();
      }),
    );

    // Service count
    _subscriptions.add(
      _serviceRepo.watchCount().listen((count) {
        _serviceCount = count;
        _checkLoadingDone();
        notifyListeners();
      }),
    );

    // Monthly service count
    _subscriptions.add(
      _serviceRepo.watchMonthlyCount().listen((count) {
        _monthlyServiceCount = count;
        _checkLoadingDone();
        notifyListeners();
      }),
    );

    // Total revenue
    _subscriptions.add(
      _serviceRepo.watchTotalRevenue().listen((revenue) {
        _totalRevenue = revenue;
        _checkLoadingDone();
        notifyListeners();
      }),
    );

    // Recent services with vehicle info
    _subscriptions.add(
      _serviceRepo.watchRecentWithVehicle(limit: 10).listen((services) {
        _recentServices = List.unmodifiable(services);
        _checkLoadingDone();
        notifyListeners();
      }),
    );
  }

  int _streamsDone = 0;

  void _checkLoadingDone() {
    _streamsDone++;
    if (_streamsDone >= 5 && _isLoading) {
      _isLoading = false;
    }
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
