import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/service_with_vehicle.dart';
import '../../providers/service_provider.dart';
import '../../widgets/dialogs/confirm_dialog.dart';
import '../../widgets/primary_button.dart';
import 'add_edit_service_dialog.dart';

/// Service list screen.
///
/// DataTable: Plat, Tanggal, Mekanik, Total, Catatan, Aksi.
/// Filter by vehicle + date range.
class ServiceListScreen extends StatelessWidget {
  const ServiceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ServiceProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final services = provider.filteredServices;

        return Column(
          children: [
            // ── Toolbar ────────────────────────────────────────
            _buildToolbar(context, provider),

            // ── Table ──────────────────────────────────────────
            Expanded(
              child: services.isEmpty
                  ? _buildEmptyState(context, provider)
                  : _buildDataTable(context, provider, services),
            ),

            // ── Pagination ─────────────────────────────────────
            if (provider.totalCount > provider.pageSize)
              _buildPagination(provider),
          ],
        );
      },
    );
  }

  Widget _buildToolbar(BuildContext context, ServiceProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Row(
        children: [
          // Vehicle filter
          if (provider.vehicles.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  hint: Text('Semua Kendaraan',
                      style: AppTypography.bodySmall),
                  value: provider.vehicleIdFilter,
                  isDense: true,
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua Kendaraan'),
                    ),
                    ...provider.vehicles.map((v) => DropdownMenuItem<int?>(
                          value: v.id,
                          child: Text(v.plateNumber),
                        )),
                  ],
                  onChanged: provider.setVehicleFilter,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],

          // Date filter
          _DateFilterButton(
            fromDate: provider.fromDateFilter,
            toDate: provider.toDateFilter,
            onChanged: (from, to) =>
                provider.setDateFilter(from: from, to: to),
          ),
          const SizedBox(width: 8),

          // Clear filters
          if (provider.vehicleIdFilter != null ||
              provider.fromDateFilter != null ||
              provider.toDateFilter != null)
            TextButton.icon(
              onPressed: provider.clearFilters,
              icon: const Icon(Icons.filter_alt_off, size: 18),
              label: const Text('Reset'),
            ),

          const Spacer(),

          PrimaryButton(
            label: 'Tambah Servis',
            icon: Icons.add,
            onPressed: () => AddEditServiceDialog.show(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDataTable(
    BuildContext context,
    ServiceProvider provider,
    List<ServiceWithVehicle> services,
  ) {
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
                DataColumn(label: Text('Tanggal')),
                DataColumn(label: Text('Mekanik')),
                DataColumn(label: Text('Total Biaya'), numeric: true),
                DataColumn(label: Text('Catatan')),
                DataColumn(label: Text('Aksi')),
              ],
              rows: services.map((svc) {
                return DataRow(
                  cells: [
                    DataCell(Text(
                      svc.plateNumber,
                      style: AppTypography.tableCell.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    )),
                    DataCell(Text(
                      DateFormat('dd MMM yyyy')
                          .format(svc.service.serviceDate),
                      style: AppTypography.tableCell,
                    )),
                    DataCell(Text(
                      svc.service.mechanic ?? '-',
                      style: AppTypography.tableCell,
                    )),
                    DataCell(Text(
                      svc.formattedCost,
                      style: AppTypography.tableCell.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    )),
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: Text(
                          svc.service.notes ?? '-',
                          style: AppTypography.tableCell.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(_buildActions(context, provider, svc)),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    ServiceProvider provider,
    ServiceWithVehicle svc,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.edit, size: 18),
          color: AppColors.warning,
          onPressed: () => _editService(context, provider, svc),
          tooltip: 'Edit',
          splashRadius: 16,
        ),
        IconButton(
          icon: const Icon(Icons.delete, size: 18),
          color: AppColors.danger,
          onPressed: () => _deleteService(context, provider, svc),
          tooltip: 'Hapus',
          splashRadius: 16,
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, ServiceProvider provider) {
    final hasFilters = provider.vehicleIdFilter != null ||
        provider.fromDateFilter != null ||
        provider.toDateFilter != null;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.search_off : Icons.build_outlined,
            size: 64,
            color: AppColors.textHint.withAlpha(100),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilters
                ? 'Tidak ada servis yang cocok dengan filter.'
                : 'Belum ada data servis.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.textHint),
          ),
          if (!hasFilters) ...[
            const SizedBox(height: 8),
            PrimaryButton(
              label: 'Tambah Servis Pertama',
              icon: Icons.add,
              onPressed: () => AddEditServiceDialog.show(context),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPagination(ServiceProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Halaman ${provider.currentPage} dari ${provider.totalPages}',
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

  Future<void> _editService(
    BuildContext context,
    ServiceProvider provider,
    ServiceWithVehicle svc,
  ) async {
    final items = await provider.getServiceItems(svc.service.id);
    if (context.mounted) {
      await AddEditServiceDialog.show(
        context,
        service: svc.service,
        existingItems: items,
      );
    }
  }

  Future<void> _deleteService(
    BuildContext context,
    ServiceProvider provider,
    ServiceWithVehicle svc,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Hapus Servis',
      message:
          'Yakin ingin menghapus servis ${svc.plateNumber} '
          'tanggal ${DateFormat('dd MMM yyyy').format(svc.service.serviceDate)}?\n'
          'Semua item servis juga akan dihapus.',
      confirmLabel: 'Hapus',
      isDanger: true,
    );

    if (confirmed && context.mounted) {
      final success = await provider.deleteService(svc.service.id);
      if (success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Servis berhasil dihapus.'),
            backgroundColor: AppColors.success,
          ),
        );
      } else if (!success && context.mounted) {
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
// DATE FILTER BUTTON
// ─────────────────────────────────────────────────────────────────────────────

class _DateFilterButton extends StatelessWidget {
  const _DateFilterButton({
    required this.fromDate,
    required this.toDate,
    required this.onChanged,
  });

  final DateTime? fromDate;
  final DateTime? toDate;
  final void Function(DateTime? from, DateTime? to) onChanged;

  @override
  Widget build(BuildContext context) {
    final hasFilter = fromDate != null || toDate != null;
    final label = hasFilter
        ? '${fromDate != null ? DateFormat('dd/MM/yy').format(fromDate!) : '...'}'
            ' - '
            '${toDate != null ? DateFormat('dd/MM/yy').format(toDate!) : '...'}'
        : 'Filter Tanggal';

    return OutlinedButton.icon(
      onPressed: () => _showPicker(context),
      icon: const Icon(Icons.date_range, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor:
            hasFilter ? AppColors.primary : AppColors.textSecondary,
        side: BorderSide(
          color: hasFilter ? AppColors.primary : AppColors.border,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Future<void> _showPicker(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: fromDate != null && toDate != null
          ? DateTimeRange(start: fromDate!, end: toDate!)
          : null,
    );
    if (picked != null) {
      onChanged(picked.start, picked.end);
    }
  }
}
