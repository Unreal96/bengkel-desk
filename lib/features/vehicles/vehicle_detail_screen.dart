import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../database/app_database.dart';
import '../../models/service_with_vehicle.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/service_repository.dart';
import '../../widgets/danger_button.dart';
import '../../widgets/dialogs/confirm_dialog.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../services/add_edit_service_dialog.dart';
import 'add_edit_vehicle_dialog.dart';

/// Vehicle detail screen — shows vehicle info + service timeline.
///
/// Displays vehicle details, edit/delete actions, and the service timeline.
class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({super.key, required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Back button ─────────────────────────────────────
          _buildBackButton(context),
          const SizedBox(height: 16),

          // ── Vehicle Info Card ───────────────────────────────
          _buildInfoCard(context),
          const SizedBox(height: 24),

          // ── Service Timeline ────────────────────────────────
          _buildServiceTimeline(context),
        ],
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return TextButton.icon(
      onPressed: () {
        context.read<VehicleProvider>().clearSelection();
      },
      icon: const Icon(Icons.arrow_back, size: 18),
      label: const Text('Kembali ke Daftar'),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header with actions ────────────────────────────
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(25),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.directions_car,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.plateNumber,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          vehicle.vehicleType,
                          vehicle.brand,
                          vehicle.model,
                          vehicle.year?.toString(),
                        ].where((e) => e != null && e.isNotEmpty).join(' • '),
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                SecondaryButton(
                  label: 'Edit',
                  icon: Icons.edit,
                  onPressed: () => _editVehicle(context),
                ),
                const SizedBox(width: 8),
                DangerButton(
                  label: 'Hapus',
                  icon: Icons.delete,
                  onPressed: () => _deleteVehicle(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 20),

            // ── Detail fields ──────────────────────────────────
            Wrap(
              spacing: 32,
              runSpacing: 16,
              children: [
                _DetailField(
                  label: 'Warna',
                  value: vehicle.color ?? '-',
                  icon: Icons.palette,
                ),
                _DetailField(
                  label: 'Nomor Mesin',
                  value: vehicle.engineNumber ?? '-',
                  icon: Icons.pin_outlined,
                ),
                _DetailField(
                  label: 'Nama Pemilik',
                  value: vehicle.ownerName ?? '-',
                  icon: Icons.person,
                ),
                _DetailField(
                  label: 'Telepon',
                  value: vehicle.ownerPhone ?? '-',
                  icon: Icons.phone,
                ),
                _DetailField(
                  label: 'Terdaftar',
                  value: DateFormat('dd MMM yyyy').format(vehicle.createdAt),
                  icon: Icons.calendar_today,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceTimeline(BuildContext context) {
    final serviceRepo = context.read<ServiceRepository>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Servis',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            PrimaryButton(
              label: 'Tambah Servis',
              icon: Icons.add,
              onPressed: () {
                AddEditServiceDialog.show(
                  context,
                  preselectedVehicleId: vehicle.id,
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<Service>>(
          stream: serviceRepo.watchByVehicleId(vehicle.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final services = snapshot.data ?? [];

            if (services.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.build_outlined,
                          size: 48,
                          color: AppColors.textHint.withAlpha(100),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada riwayat servis untuk kendaraan ini.',
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return Card(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: services.asMap().entries.map((entry) {
                    final index = entry.key;
                    final service = entry.value;
                    return _ServiceTimelineItem(
                      service: service,
                      isLast: index == services.length - 1,
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _editVehicle(BuildContext context) async {
    final result = await AddEditVehicleDialog.show(
      context,
      vehicle: vehicle,
    );
    if (result == true && context.mounted) {
      context.read<VehicleProvider>().refreshSelectedVehicle();
    }
  }

  Future<void> _deleteVehicle(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Hapus Kendaraan',
      message:
          'Yakin ingin menghapus kendaraan ${vehicle.plateNumber}?\n'
          'Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Hapus',
      isDanger: true,
    );

    if (confirmed == true && context.mounted) {
      final provider = context.read<VehicleProvider>();
      final success = await provider.deleteVehicle(vehicle.id);
      if (!success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Gagal menghapus.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DETAIL FIELD
// ─────────────────────────────────────────────────────────────────────────────

class _DetailField extends StatelessWidget {
  const _DetailField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textHint),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textHint,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SERVICE TIMELINE ITEM
// ─────────────────────────────────────────────────────────────────────────────

class _ServiceTimelineItem extends StatelessWidget {
  const _ServiceTimelineItem({
    required this.service,
    required this.isLast,
  });

  final Service service;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.divider),
              ),
      ),
      child: Row(
        children: [
          // Timeline dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withAlpha(50),
                width: 3,
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Date
          SizedBox(
            width: 100,
            child: Text(
              DateFormat('dd MMM yyyy').format(service.serviceDate),
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Mechanic
          Expanded(
            child: Text(
              service.mechanic ?? '-',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),

          // Notes
          Expanded(
            flex: 2,
            child: Text(
              service.notes ?? '-',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textHint,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Cost
          Text(
            ServiceWithVehicle.formatCurrency(service.totalCost),
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
