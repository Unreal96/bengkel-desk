import 'package:drift/drift.dart';

/// Vehicles table — master data for registered vehicles.
///
/// plate_number is UNIQUE (one plate = one vehicle).
class Vehicles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get plateNumber => text().unique()();
  TextColumn get vehicleType => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get model => text().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get engineNumber => text().nullable()();
  TextColumn get ownerName => text().nullable()();
  TextColumn get ownerPhone => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
