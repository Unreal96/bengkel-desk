import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_typography.dart';
import '../../database/app_database.dart';
import '../../models/service_with_vehicle.dart';
import '../../providers/history_provider.dart';

/// History (Riwayat) screen.
///
/// Full service history with search, filter (vehicle + date range),
/// expandable rows showing service items, and export action.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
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
        context.read<HistoryProvider>().setSearchQuery(query);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HistoryProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final services = provider.filteredServices;

        return Column(
          children: [
            _buildToolbar(context, provider),
            Expanded(
              child: services.isEmpty
                  ? _buildEmptyState(provider)
                  : _buildServiceList(context, provider, services),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolbar(BuildContext context, HistoryProvider provider) {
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
                hintText: 'Cari plat, mekanik, catatan...',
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
            const SizedBox(width: 8),
          ],

          // Date range
          _DateRangeButton(
            fromDate: provider.fromDate,
            toDate: provider.toDate,
            onChanged: provider.setDateRange,
          ),
          const SizedBox(width: 8),

          if (provider.hasFilters)
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                provider.clearFilters();
              },
              icon: const Icon(Icons.filter_alt_off, size: 18),
              label: const Text('Reset'),
            ),

          const Spacer(),

          // Result count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${provider.totalFiltered} servis',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceList(
    BuildContext context,
    HistoryProvider provider,
    List<ServiceWithVehicle> services,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: services.length,
      itemBuilder: (context, index) {
        final svc = services[index];
        final isExpanded = provider.isExpanded(svc.service.id);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Column(
            children: [
              // ── Main row (clickable) ─────────────────────────
              InkWell(
                onTap: () => provider.toggleExpanded(svc.service.id),
                borderRadius: isExpanded
                    ? const BorderRadius.vertical(top: Radius.circular(12))
                    : BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      // Expand icon
                      AnimatedRotation(
                        turns: isExpanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: const Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: AppColors.textHint,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Plate
                      SizedBox(
                        width: 120,
                        child: Text(
                          svc.plateNumber,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Date
                      SizedBox(
                        width: 110,
                        child: Text(
                          DateFormat('dd MMM yyyy')
                              .format(svc.service.serviceDate),
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Mechanic
                      Expanded(
                        child: Text(
                          svc.service.mechanic ?? '-',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),

                      // Notes
                      Expanded(
                        flex: 2,
                        child: Text(
                          svc.service.notes ?? '-',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textHint,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Total
                      SizedBox(
                        width: 140,
                        child: Text(
                          svc.formattedCost,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Expanded detail ──────────────────────────────
              if (isExpanded)
                _ExpandedDetail(
                  serviceId: svc.service.id,
                  items: provider.getItems(svc.service.id),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(HistoryProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            provider.hasFilters ? Icons.search_off : Icons.history,
            size: 64,
            color: AppColors.textHint.withAlpha(100),
          ),
          const SizedBox(height: 16),
          Text(
            provider.hasFilters
                ? 'Tidak ada riwayat yang cocok.'
                : 'Belum ada riwayat servis.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EXPANDED DETAIL (service items table)
// ─────────────────────────────────────────────────────────────────────────────

class _ExpandedDetail extends StatelessWidget {
  const _ExpandedDetail({
    required this.serviceId,
    required this.items,
  });

  final int serviceId;
  final List<ServiceItem>? items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(56, 0, 20, 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: items == null
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          : items!.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Tidak ada item servis.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      'Detail Item Servis',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Items table
                    Table(
                      columnWidths: const {
                        0: FlexColumnWidth(4),
                        1: FixedColumnWidth(60),
                        2: FixedColumnWidth(120),
                        3: FixedColumnWidth(130),
                      },
                      children: [
                        // Header
                        TableRow(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          children: [
                            _tableHeader('Pekerjaan'),
                            _tableHeader('Qty'),
                            _tableHeader('Harga'),
                            _tableHeader('Subtotal'),
                          ],
                        ),
                        // Data rows
                        ...items!.map((item) {
                          return TableRow(
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom:
                                    BorderSide(color: AppColors.divider),
                              ),
                            ),
                            children: [
                              _tableCell(item.jobName),
                              _tableCell(item.quantity.toString()),
                              _tableCell(_formatCurrency(item.price)),
                              _tableCell(
                                _formatCurrency(
                                    item.price * item.quantity),
                                bold: true,
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ],
                ),
    );
  }

  Widget _tableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: AppColors.textHint,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _tableCell(String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Text(
        text,
        style: AppTypography.bodySmall.copyWith(
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  String _formatCurrency(double value) {
    final v = value.toInt();
    final formatted = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
        );
    return 'Rp $formatted';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DATE RANGE BUTTON
// ─────────────────────────────────────────────────────────────────────────────

class _DateRangeButton extends StatelessWidget {
  const _DateRangeButton({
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
