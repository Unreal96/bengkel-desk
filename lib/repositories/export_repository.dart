import 'dart:io';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';

/// Repository for exporting data to CSV.
///
/// Exports application data to CSV.
/// Files are saved to `data/exports/`.
class ExportRepository {
  ExportRepository(this._db);

  final AppDatabase _db;

  /// Returns the export directory path.
  String get _exportDir {
    final appDir = p.dirname(Platform.resolvedExecutable);
    return p.join(appDir, AppConstants.exportFolder);
  }

  /// Export all vehicles to CSV.
  ///
  /// Returns the path to the generated CSV file.
  Future<String> exportVehicles() async {
    final vehicles = await _db.select(_db.vehicles).get();

    final headers = [
      'ID',
      'Plat Nomor',
      'Jenis',
      'Merk',
      'Model',
      'Tahun',
      'Warna',
      'Nomor Mesin',
      'Nama Pemilik',
      'Telepon Pemilik',
      'Dibuat',
      'Diperbarui',
    ];

    final rows = vehicles.map((v) => [
          v.id,
          v.plateNumber,
          v.vehicleType ?? '',
          v.brand ?? '',
          v.model ?? '',
          v.year?.toString() ?? '',
          v.color ?? '',
          v.engineNumber ?? '',
          v.ownerName ?? '',
          v.ownerPhone ?? '',
          _formatDate(v.createdAt),
          _formatDate(v.updatedAt),
        ]);

    return _writeCsv('kendaraan', headers, rows.toList());
  }

  /// Export all services with their items to CSV.
  ///
  /// Returns the path to the generated CSV file.
  Future<String> exportServices() async {
    // Join services with vehicles for plate number
    final query = _db.select(_db.services).join([
      innerJoin(
        _db.vehicles,
        _db.vehicles.id.equalsExp(_db.services.vehicleId),
      ),
    ]);
    query.orderBy([OrderingTerm.desc(_db.services.serviceDate)]);

    final results = await query.get();

    final headers = [
      'ID Servis',
      'Plat Nomor',
      'Tanggal Servis',
      'Mekanik',
      'Total Biaya',
      'Catatan',
      'Dibuat',
      'Diperbarui',
    ];

    final rows = results.map((row) {
      final service = row.readTable(_db.services);
      final vehicle = row.readTable(_db.vehicles);
      return [
        service.id,
        vehicle.plateNumber,
        _formatDate(service.serviceDate),
        service.mechanic ?? '',
        service.totalCost.toStringAsFixed(0),
        service.notes ?? '',
        _formatDate(service.createdAt),
        _formatDate(service.updatedAt),
      ];
    });

    return _writeCsv('servis', headers, rows.toList());
  }

  /// Export service items to CSV.
  Future<String> exportServiceItems() async {
    final items = await _db.select(_db.serviceItems).get();

    final headers = [
      'ID Item',
      'ID Servis',
      'Nama Pekerjaan',
      'Jumlah',
      'Harga',
      'Subtotal',
    ];

    final rows = items.map((item) => [
          item.id,
          item.serviceId,
          item.jobName,
          item.quantity,
          item.price.toStringAsFixed(0),
          (item.price * item.quantity).toStringAsFixed(0),
        ]);

    return _writeCsv('item-servis', headers, rows.toList());
  }

  /// Writes CSV data to a file and returns the file path.
  Future<String> _writeCsv(
    String prefix,
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    // Ensure export directory exists
    final exportDirectory = Directory(_exportDir);
    if (!exportDirectory.existsSync()) {
      await exportDirectory.create(recursive: true);
    }

    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(
      DateTime.now(),
    );
    final filePath = p.join(_exportDir, '$prefix-$timestamp.csv');

    final csvData = const CsvEncoder().convert([headers, ...rows]);
    final file = File(filePath);
    await file.writeAsString(csvData);

    if (kDebugMode) {
      debugPrint('[ExportRepository] CSV exported: $filePath');
    }

    return filePath;
  }

  String _formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(date);
  }
}
