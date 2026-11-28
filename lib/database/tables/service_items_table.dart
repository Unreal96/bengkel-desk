import 'package:drift/drift.dart';

import 'services_table.dart';

/// Service items table — individual work/part items within a service.
///
/// FK to services.id with ON DELETE RESTRICT.
/// quantity defaults to 1 for single work items.
class ServiceItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get serviceId => integer().references(Services, #id)();
  TextColumn get jobName => text()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  RealColumn get price => real().withDefault(const Constant(0))();
}
