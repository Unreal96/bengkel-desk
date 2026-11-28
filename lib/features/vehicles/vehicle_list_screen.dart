import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_typography.dart';
import '../../database/app_database.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/dialogs/confirm_dialog.dart';
import '../../widgets/primary_button.dart';
import 'add_edit_vehicle_dialog.dart';

/// Vehicle list screen.
///
/// DataTable with columns: Plat, Merk, Model, Pemilik, Aksi.
/// Search realtime (debounce 300ms) + filter merk/jenis.
/// Pagination 50 rows/page.
class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String query) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceDurationMs),
      () {
        context.read<VehicleProvider>().setSearchQuery(query);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VehicleProvider>(
      builder: (context, provider, _) {
        if (_searchController.text != provider.searchQuery) {
          _searchController.value = _searchController.value.copyWith(
            text: provider.searchQuery,
            selection: TextSelection.collapsed(
              offset: provider.searchQuery.length,
            ),
            composing: TextRange.empty,
          );
        }

        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            // ── Toolbar ────────────────────────────────────────
            _buildToolbar(context, provider),

            // ── Table ──────────────────────────────────────────
            Expanded(
              child: provider.vehicles.isEmpty
                  ? _buildEmptyState(provider)
                  : _buildDataTable(context, provider),
            ),

            // ── Pagination ─────────────────────────────────────
            if (provider.totalCount > provider.pageSize)
              _buildPagination(provider),
          ],
        );
      },
    );
  }

  Widget _buildToolbar(BuildContext context, VehicleProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Row(
        children: [
          // Search
          Expanded(
            flex: 3,
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Cari plat, merk, model, pemilik...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                        splashRadius: 16,
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Brand filter
          if (provider.availableBrands.isNotEmpty) ...[
            _FilterDropdown(
              hint: 'Merk',
              value: provider.brandFilter,
              items: provider.availableBrands,
              onChanged: provider.setBrandFilter,
            ),
            const SizedBox(width: 8),
          ],

          // Type filter
          if (provider.availableTypes.isNotEmpty) ...[
            _FilterDropdown(
              hint: 'Jenis',
              value: provider.typeFilter,
              items: provider.availableTypes,
              onChanged: provider.setTypeFilter,
            ),
            const SizedBox(width: 8),
          ],

          // Clear filters
          if (provider.searchQuery.isNotEmpty ||
              provider.brandFilter != null ||
              provider.typeFilter != null)
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                provider.clearFilters();
              },
              icon: const Icon(Icons.filter_alt_off, size: 18),
              label: const Text('Reset'),
            ),

          const Spacer(),

          // Add button
          PrimaryButton(
            label: 'Tambah Kendaraan',
            icon: Icons.add,
            onPressed: () => _showAddDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDataTable(BuildContext context, VehicleProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Card(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            child: DataTable(
              headingRowHeight: 48,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 56,
              columnSpacing: 20,
              horizontalMargin: 16,
              showCheckboxColumn: false,
              headingRowColor:
                  WidgetStateProperty.all(AppColors.surfaceVariant),
              columns: const [
                DataColumn(label: Text('Plat Nomor')),
                DataColumn(label: Text('Jenis')),
                DataColumn(label: Text('Merk')),
                DataColumn(label: Text('Model')),
                DataColumn(label: Text('Pemilik')),
                DataColumn(label: Text('Telepon')),
                DataColumn(label: Text('Aksi')),
              ],
              rows: provider.vehicles.map((vehicle) {
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        vehicle.plateNumber,
                        style: AppTypography.tableCell.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      onTap: () => _showDetail(context, vehicle),
                    ),
                    DataCell(Text(
                      vehicle.vehicleType ?? '-',
                      style: AppTypography.tableCell,
                    )),
                    DataCell(Text(
                      vehicle.brand ?? '-',
                      style: AppTypography.tableCell,
                    )),
                    DataCell(Text(
                      vehicle.model ?? '-',
                      style: AppTypography.tableCell,
                    )),
                    DataCell(Text(
                      vehicle.ownerName ?? '-',
                      style: AppTypography.tableCell,
                    )),
                    DataCell(Text(
                      vehicle.ownerPhone ?? '-',
                      style: AppTypography.tableCell,
                    )),
                    DataCell(_buildActions(context, vehicle)),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, Vehicle vehicle) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.visibility, size: 18),
          color: AppColors.primary,
          onPressed: () => _showDetail(context, vehicle),
          tooltip: 'Detail',
          splashRadius: 16,
        ),
        IconButton(
          icon: const Icon(Icons.edit, size: 18),
          color: AppColors.warning,
          onPressed: () => _showEditDialog(context, vehicle),
          tooltip: 'Edit',
          splashRadius: 16,
        ),
        IconButton(
          icon: const Icon(Icons.delete, size: 18),
          color: AppColors.danger,
          onPressed: () => _confirmDelete(context, vehicle),
          tooltip: 'Hapus',
          splashRadius: 16,
        ),
      ],
    );
  }

  Widget _buildEmptyState(VehicleProvider provider) {
    final hasFilters = provider.searchQuery.isNotEmpty ||
        provider.brandFilter != null ||
        provider.typeFilter != null;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.search_off : Icons.directions_car_outlined,
            size: 64,
            color: AppColors.textHint.withAlpha(100),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilters
                ? 'Tidak ada kendaraan yang cocok.'
                : 'Belum ada kendaraan terdaftar.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.textHint),
          ),
          const SizedBox(height: 8),
          if (!hasFilters)
            PrimaryButton(
              label: 'Tambah Kendaraan Pertama',
              icon: Icons.add,
              onPressed: () => _showAddDialog(context),
            ),
        ],
      ),
    );
  }

  Widget _buildPagination(VehicleProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Menampilkan ${provider.vehicles.length} dari ${provider.totalCount} kendaraan',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                onPressed: provider.currentPage > 1
                    ? () => provider.setPage(provider.currentPage - 1)
                    : null,
                splashRadius: 18,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${provider.currentPage} / ${provider.totalPages}',
                  style: AppTypography.label,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                onPressed: provider.currentPage < provider.totalPages
                    ? () => provider.setPage(provider.currentPage + 1)
                    : null,
                splashRadius: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Dialogs & Navigation ─────────────────────────────────────

  Future<void> _showAddDialog(BuildContext context) async {
    await AddEditVehicleDialog.show(context);
  }

  Future<void> _showEditDialog(BuildContext context, Vehicle vehicle) async {
    await AddEditVehicleDialog.show(context, vehicle: vehicle);
  }

  void _showDetail(BuildContext context, Vehicle vehicle) {
    context.read<VehicleProvider>().selectVehicle(vehicle);
  }

  Future<void> _confirmDelete(BuildContext context, Vehicle vehicle) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Hapus Kendaraan',
      message: 'Yakin ingin menghapus kendaraan ${vehicle.plateNumber}?\n'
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
      } else if (success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kendaraan ${vehicle.plateNumber} berhasil dihapus.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FILTER DROPDOWN
// ─────────────────────────────────────────────────────────────────────────────

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          hint: Text(hint, style: AppTypography.bodySmall),
          value: value,
          isDense: true,
          items: [
            DropdownMenuItem<String>(
              value: null,
              child: Text('Semua $hint',
                  style: AppTypography.bodySmall),
            ),
            ...items.map((item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, style: AppTypography.bodySmall),
                )),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
