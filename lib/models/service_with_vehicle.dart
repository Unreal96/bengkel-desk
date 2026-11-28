import '../database/app_database.dart';

/// DTO for displaying a service record alongside its vehicle info.
///
/// Used in Dashboard (recent services table) and History screen.
/// This is a UI model, not a Drift entity.
class ServiceWithVehicle {
  const ServiceWithVehicle({
    required this.service,
    required this.vehicle,
  });

  final Service service;
  final Vehicle vehicle;

  /// Convenience: vehicle plate number.
  String get plateNumber => vehicle.plateNumber;

  /// Convenience: formatted total cost.
  String get formattedCost => formatCurrency(service.totalCost);

  /// Format a number as Indonesian currency (dot separators).
  static String formatCurrency(double value) {
    if (value == value.roundToDouble()) {
      return 'Rp ${value.toInt().toString().replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
            (match) => '${match[1]}.',
          )}';
    }
    return 'Rp ${value.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
        )}';
  }
}
