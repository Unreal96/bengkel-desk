import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workshop_management/database/app_database.dart';
import 'package:workshop_management/repositories/service_repository.dart';
import 'package:workshop_management/repositories/vehicle_repository.dart';

void main() {
  late AppDatabase database;
  late VehicleRepository vehicleRepository;
  late ServiceRepository serviceRepository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    vehicleRepository = VehicleRepository(database);
    serviceRepository = ServiceRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('service total cost is calculated from item price x quantity', () async {
    final vehicleId = await vehicleRepository.insert(
      VehiclesCompanion.insert(
        plateNumber: 'B 1234 TEST',
        brand: const Value('Honda'),
        model: const Value('Beat'),
      ),
    );

    final serviceId = await serviceRepository.insertWithItems(
      service: ServicesCompanion.insert(
        vehicleId: vehicleId,
        mechanic: const Value('Agus'),
        notes: const Value('Servis berkala'),
      ),
      items: [
        ServiceItemsCompanion.insert(
          serviceId: 0,
          jobName: 'Oli Mesin',
          quantity: const Value(2),
          price: const Value(75000.0),
        ),
        ServiceItemsCompanion.insert(
          serviceId: 0,
          jobName: 'Filter Udara',
          quantity: const Value(1),
          price: const Value(25000.0),
        ),
      ],
    );

    final service = await serviceRepository.getById(serviceId);
    final items = await serviceRepository.getItemsByServiceId(serviceId);

    expect(service, isA<Service>());
    expect(service!.totalCost, 175000);
    expect(items, hasLength(2));
  });

  test('vehicle search returns matching plate brand and model', () async {
    await vehicleRepository.insert(
      VehiclesCompanion.insert(
        plateNumber: 'B 1111 AAA',
        brand: const Value('Toyota'),
        model: const Value('Avanza'),
      ),
    );
    await vehicleRepository.insert(
      VehiclesCompanion.insert(
        plateNumber: 'D 2222 BBB',
        brand: const Value('Honda'),
        model: const Value('Brio'),
      ),
    );

    final byPlate = await vehicleRepository.watchSearch('1111').first;
    final byBrand = await vehicleRepository.watchSearch('Honda').first;
    final byModel = await vehicleRepository.watchSearch('Avanza').first;

    expect(byPlate, hasLength(1));
    expect(byPlate.first.plateNumber, 'B 1111 AAA');
    expect(byBrand, hasLength(1));
    expect(byBrand.first.brand, 'Honda');
    expect(byModel, hasLength(1));
    expect(byModel.first.model, 'Avanza');
  });
}
