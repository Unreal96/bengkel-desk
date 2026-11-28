import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/service_with_vehicle.dart';

/// Repository for service CRUD operations, including service items.
///
/// The repository directly accesses AppDatabase (no DAO).
/// Returns Stream for reactive data (lists), Future for one-shot operations.
class ServiceRepository {
  ServiceRepository(this._db);

  final AppDatabase _db;

  // ── Reactive queries (Stream) ──────────────────────────────────

  /// Watch all services ordered by date (newest first).
  Stream<List<Service>> watchAll() {
    return (_db.select(_db.services)
          ..orderBy([
            (t) => OrderingTerm.desc(t.serviceDate),
          ]))
        .watch();
  }

  /// Watch recent services (for dashboard).
  Stream<List<Service>> watchRecent({int limit = 10}) {
    return (_db.select(_db.services)
          ..orderBy([(t) => OrderingTerm.desc(t.serviceDate)])
          ..limit(limit))
        .watch();
  }

  /// Watch services for a specific vehicle (timeline).
  Stream<List<Service>> watchByVehicleId(int vehicleId) {
    return (_db.select(_db.services)
          ..where((t) => t.vehicleId.equals(vehicleId))
          ..orderBy([(t) => OrderingTerm.desc(t.serviceDate)]))
        .watch();
  }

  /// Watch items for a specific service.
  Stream<List<ServiceItem>> watchItemsByServiceId(int serviceId) {
    return (_db.select(_db.serviceItems)
          ..where((t) => t.serviceId.equals(serviceId)))
        .watch();
  }

  /// Watch total service count (for dashboard).
  Stream<int> watchCount() {
    final countExp = _db.services.id.count();
    final query = _db.selectOnly(_db.services)..addColumns([countExp]);
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  /// Watch total revenue (for dashboard).
  Stream<double> watchTotalRevenue() {
    final sumExp = _db.services.totalCost.sum();
    final query = _db.selectOnly(_db.services)..addColumns([sumExp]);
    return query.watchSingle().map((row) => row.read(sumExp) ?? 0.0);
  }

  /// Watch recent services joined with vehicle data (for dashboard table).
  Stream<List<ServiceWithVehicle>> watchRecentWithVehicle({int limit = 10}) {
    final query = _db.select(_db.services).join([
      innerJoin(
        _db.vehicles,
        _db.vehicles.id.equalsExp(_db.services.vehicleId),
      ),
    ]);
    query.orderBy([OrderingTerm.desc(_db.services.serviceDate)]);
    query.limit(limit);

    return query.watch().map((rows) {
      return rows.map((row) {
        return ServiceWithVehicle(
          service: row.readTable(_db.services),
          vehicle: row.readTable(_db.vehicles),
        );
      }).toList();
    });
  }

  /// Watch count of services this month (for dashboard stat card).
  Stream<int> watchMonthlyCount() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final countExp = _db.services.id.count();

    final query = _db.selectOnly(_db.services)
      ..addColumns([countExp])
      ..where(_db.services.serviceDate.isBiggerOrEqualValue(startOfMonth));

    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  // ── One-shot operations (Future) ──────────────────────────────

  /// Get a single service by ID.
  Future<Service?> getById(int id) {
    return (_db.select(_db.services)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Get items for a specific service.
  Future<List<ServiceItem>> getItemsByServiceId(int serviceId) {
    return (_db.select(_db.serviceItems)
          ..where((t) => t.serviceId.equals(serviceId)))
        .get();
  }

  /// Insert a new service with its items.
  ///
  /// Uses a transaction to ensure atomicity.
  /// Total cost is auto-calculated from items (price × quantity).
  Future<int> insertWithItems({
    required ServicesCompanion service,
    required List<ServiceItemsCompanion> items,
  }) async {
    return _db.transaction(() async {
      // Calculate total cost from items
      double totalCost = 0;
      for (final item in items) {
        final price = item.price.value;
        final quantity = item.quantity.value;
        totalCost += price * quantity;
      }

      // Insert service with calculated total
      final serviceWithTotal = service.copyWith(
        totalCost: Value(totalCost),
      );
      final serviceId = await _db.into(_db.services).insert(serviceWithTotal);

      // Insert all items
      for (final item in items) {
        await _db.into(_db.serviceItems).insert(
              item.copyWith(serviceId: Value(serviceId)),
            );
      }

      return serviceId;
    });
  }

  /// Update an existing service and its items.
  ///
  /// Deletes all existing items and re-inserts the new ones.
  Future<void> updateWithItems({
    required Service service,
    required List<ServiceItemsCompanion> items,
  }) async {
    await _db.transaction(() async {
      // Calculate total cost from items
      double totalCost = 0;
      for (final item in items) {
        final price = item.price.value;
        final quantity = item.quantity.value;
        totalCost += price * quantity;
      }

      // Update service
      final updated = service.copyWith(
        totalCost: totalCost,
        updatedAt: DateTime.now(),
      );
      await _db.update(_db.services).replace(updated);

      // Delete existing items, then insert new ones
      await (_db.delete(_db.serviceItems)
            ..where((t) => t.serviceId.equals(service.id)))
          .go();

      for (final item in items) {
        await _db.into(_db.serviceItems).insert(
              item.copyWith(serviceId: Value(service.id)),
            );
      }
    });
  }

  /// Delete a service by ID.
  ///
  /// Will throw FK constraint error if service has items (RESTRICT).
  /// Caller should delete items first, or use [deleteWithItems].
  Future<int> delete(int id) {
    return (_db.delete(_db.services)..where((t) => t.id.equals(id))).go();
  }

  /// Delete a service and all its items in a transaction.
  Future<void> deleteWithItems(int serviceId) async {
    await _db.transaction(() async {
      // Delete items first (FK constraint)
      await (_db.delete(_db.serviceItems)
            ..where((t) => t.serviceId.equals(serviceId)))
          .go();
      // Then delete the service
      await (_db.delete(_db.services)..where((t) => t.id.equals(serviceId)))
          .go();
    });
  }

  /// Get paginated services with optional filters.
  Future<List<Service>> getPaginated({
    required int page,
    required int pageSize,
    int? vehicleId,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final query = _db.select(_db.services)
      ..orderBy([(t) => OrderingTerm.desc(t.serviceDate)])
      ..limit(pageSize, offset: (page - 1) * pageSize);

    if (vehicleId != null) {
      query.where((t) => t.vehicleId.equals(vehicleId));
    }
    if (fromDate != null) {
      query.where(
          (t) => t.serviceDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      query.where(
          (t) => t.serviceDate.isSmallerOrEqualValue(toDate));
    }

    return query.get();
  }

  /// Get total count of services (with optional filters).
  Future<int> getCount({
    int? vehicleId,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final countExp = _db.services.id.count();
    final query = _db.selectOnly(_db.services)..addColumns([countExp]);

    if (vehicleId != null) {
      query.where(_db.services.vehicleId.equals(vehicleId));
    }
    if (fromDate != null) {
      query.where(
          _db.services.serviceDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      query.where(
          _db.services.serviceDate.isSmallerOrEqualValue(toDate));
    }

    final result = await query.getSingle();
    return result.read(countExp) ?? 0;
  }
}
