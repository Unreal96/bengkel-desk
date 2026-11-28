import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/vehicle_provider.dart';
import 'vehicle_detail_screen.dart';
import 'vehicle_list_screen.dart';

/// Main vehicle feature screen.
///
/// Switches between list view and detail view based on
/// VehicleProvider.selectedVehicle.
class VehicleScreen extends StatelessWidget {
  const VehicleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<VehicleProvider>(
      builder: (context, provider, _) {
        if (provider.selectedVehicle != null) {
          return VehicleDetailScreen(vehicle: provider.selectedVehicle!);
        }
        return const VehicleListScreen();
      },
    );
  }
}
