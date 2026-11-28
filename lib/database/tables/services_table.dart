import 'package:drift/drift.dart';

import 'vehicles_table.dart';

/// Services table — records of each service visit.
///
/// FK to vehicles.id with ON DELETE RESTRICT.
/// total_cost is auto-calculated from service_items (sum of price × quantity).
class Services extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId => integer().references(Vehicles, #id)();
  DateTimeColumn get serviceDate =>
      dateTime().withDefault(currentDateAndTime)();
  TextColumn get mechanic => text().nullable()();
  TextColumn get notes => text().nullable()();
  RealColumn get totalCost => real().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
