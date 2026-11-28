import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// Repository for vehicle CRUD operations.
///
/// The repository directly accesses AppDatabase (no DAO).
/// Returns Stream for reactive data (lists), Future for one-shot operations.
class VehicleRepository {
  VehicleRepository(this._db);

  final AppDatabase _db;

  // ── Reactive queries (Stream) ──────────────────────────────────

  /// Watch all vehicles, ordered by plate_number.
  Stream<List<Vehicle>> watchAll() {
    return (_db.select(_db.vehicles)
          ..orderBy([
            (t) => OrderingTerm.asc(t.plateNumber),
          ]))
        .watch();
  }

  /// Watch a single vehicle by ID.
  Stream<Vehicle?> watchById(int id) {
    return (_db.select(_db.vehicles)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  /// Watch vehicles matching a search query (plate, brand, model).
  /// Debounce should be handled at the Provider level.
  Stream<List<Vehicle>> watchSearch(String query) {
    final pattern = '%$query%';
    return (_db.select(_db.vehicles)
          ..where((t) =>
              t.plateNumber.like(pattern) |
              t.brand.like(pattern) |
              t.model.like(pattern) |
              t.ownerName.like(pattern))
          ..orderBy([
            (t) => OrderingTerm.asc(t.plateNumber),
          ]))
        .watch();
  }

  /// Watch total vehicle count (for dashboard).
  Stream<int> watchCount() {
    final countExp = _db.vehicles.id.count();
    final query = _db.selectOnly(_db.vehicles)..addColumns([countExp]);
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  // ── One-shot operations (Future) ──────────────────────────────

  /// Get a single vehicle by ID.
  Future<Vehicle?> getById(int id) {
    return (_db.select(_db.vehicles)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Get a vehicle by plate number (for uniqueness check).
  Future<Vehicle?> getByPlateNumber(String plateNumber) {
    return (_db.select(_db.vehicles)
          ..where((t) => t.plateNumber.equals(plateNumber)))
        .getSingleOrNull();
  }

  /// Insert a new vehicle. Returns the generated ID.
  ///
  /// Throws if plate_number is not unique (UNIQUE constraint).
  Future<int> insert(VehiclesCompanion vehicle) {
    return _db.into(_db.vehicles).insert(vehicle);
  }

  /// Update an existing vehicle. Returns true if a row was updated.
  Future<bool> update(Vehicle vehicle) async {
    final updated = vehicle.copyWith(updatedAt: DateTime.now());
    return _db.update(_db.vehicles).replace(updated);
  }

  /// Delete a vehicle by ID.
  ///
  /// Will throw a foreign key constraint error if the vehicle has
  /// associated services (RESTRICT). The UI must check this and
  /// show an appropriate message.
  Future<int> delete(int id) {
    return (_db.delete(_db.vehicles)..where((t) => t.id.equals(id))).go();
  }

  /// Get paginated vehicles list.
  Future<List<Vehicle>> getPaginated({
    required int page,
    required int pageSize,
    String? searchQuery,
  }) async {
    final query = _db.select(_db.vehicles)
      ..orderBy([(t) => OrderingTerm.asc(t.plateNumber)])
      ..limit(pageSize, offset: (page - 1) * pageSize);

    if (searchQuery != null && searchQuery.isNotEmpty) {
      final pattern = '%$searchQuery%';
      query.where((t) =>
          t.plateNumber.like(pattern) |
          t.brand.like(pattern) |
          t.model.like(pattern) |
          t.ownerName.like(pattern));
    }

    return query.get();
  }

  /// Get total count (optionally filtered).
  Future<int> getCount({String? searchQuery}) async {
    final countExp = _db.vehicles.id.count();
    final query = _db.selectOnly(_db.vehicles)..addColumns([countExp]);

    if (searchQuery != null && searchQuery.isNotEmpty) {
      final pattern = '%$searchQuery%';
      query.where(
        _db.vehicles.plateNumber.like(pattern) |
            _db.vehicles.brand.like(pattern) |
            _db.vehicles.model.like(pattern) |
            _db.vehicles.ownerName.like(pattern),
      );
    }

    final result = await query.getSingle();
    return result.read(countExp) ?? 0;
  }
}
