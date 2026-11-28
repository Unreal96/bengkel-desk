import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/service_with_vehicle.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/info_card.dart';

/// Dashboard screen.
///
/// Shows: 4 stat cards, recent service table (reactive via Stream),
/// and shortcut action buttons.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onAddVehicle,
    required this.onAddService,
    required this.onSearchVehicle,
    required this.onBackupDatabase,
    required this.onViewAllHistory,
  });

  final VoidCallback onAddVehicle;
  final VoidCallback onAddService;
  final VoidCallback onSearchVehicle;
  final VoidCallback onBackupDatabase;
  final VoidCallback onViewAllHistory;

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStatCards(provider),
                    const SizedBox(height: 24),
                    _buildQuickActions(context),
                    const SizedBox(height: 24),
                    _buildRecentServicesSection(context, provider),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatCards(DashboardProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000 ? 4 : 2;
        final spacing = 16.0;
        final cardWidth =
            (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: cardWidth,
              child: InfoCard(
                title: 'TOTAL KENDARAAN',
                value: provider.vehicleCount.toString(),
                subtitle: 'Kendaraan terdaftar',
                icon: Icons.directions_car,
                iconColor: AppColors.primary,
                iconBackgroundColor: AppColors.primary.withAlpha(25),
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: InfoCard(
                title: 'TOTAL SERVIS',
                value: provider.serviceCount.toString(),
                subtitle: 'Servis tercatat',
                icon: Icons.build,
                iconColor: AppColors.success,
                iconBackgroundColor: AppColors.successLight,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: InfoCard(
                title: 'SERVIS BULAN INI',
                value: provider.monthlyServiceCount.toString(),
                subtitle: DateFormat('MMMM yyyy', 'id').format(DateTime.now()),
                icon: Icons.calendar_month,
                iconColor: AppColors.warning,
                iconBackgroundColor: AppColors.warningLight,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: InfoCard(
                title: 'TOTAL PENDAPATAN',
                value: provider.formattedRevenue,
                subtitle: 'Seluruh waktu',
                icon: Icons.account_balance_wallet,
                iconColor: const Color(0xFF7B1FA2),
                iconBackgroundColor: const Color(0xFFF3E5F5),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Cepat',
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _QuickActionButton(
              icon: Icons.add_circle_outline,
              label: 'Tambah Kendaraan',
              color: AppColors.primary,
              onTap: onAddVehicle,
            ),
            _QuickActionButton(
              icon: Icons.build_circle_outlined,
              label: 'Tambah Servis',
              color: AppColors.success,
              onTap: onAddService,
            ),
            _QuickActionButton(
              icon: Icons.search,
              label: 'Cari Kendaraan',
              color: AppColors.warning,
              onTap: onSearchVehicle,
            ),
            _QuickActionButton(
              icon: Icons.backup,
              label: 'Backup Database',
              color: const Color(0xFF7B1FA2),
              onTap: onBackupDatabase,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentServicesSection(
    BuildContext context,
    DashboardProvider provider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Servis Terbaru',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            TextButton.icon(
              onPressed: onViewAllHistory,
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _RecentServicesTable(services: provider.recentServices),
      ],
    );
  }
}

class _QuickActionButton extends StatefulWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color:
                _isHovered ? widget.color.withAlpha(20) : AppColors.surface,
            border: Border.all(
              color: _isHovered ? widget.color : AppColors.border,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: widget.color.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  widget.icon,
                  size: 20,
                  color: widget.color,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                widget.label,
                style: AppTypography.bodyLarge.copyWith(
                  color: _isHovered ? widget.color : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentServicesTable extends StatelessWidget {
  const _RecentServicesTable({required this.services});

  final List<ServiceWithVehicle> services;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 48,
                  color: AppColors.textHint.withAlpha(128),
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum ada riwayat servis.',
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tambahkan kendaraan dan servis untuk memulai.',
                  style: AppTypography.bodySmall.copyWith(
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
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 48,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 56,
            columnSpacing: 24,
            horizontalMargin: 16,
            showCheckboxColumn: false,
            headingRowColor: WidgetStateProperty.all(AppColors.surfaceVariant),
            columns: const [
              DataColumn(label: Text('Plat Nomor')),
              DataColumn(label: Text('Tanggal')),
              DataColumn(label: Text('Mekanik')),
              DataColumn(label: Text('Total Biaya'), numeric: true),
              DataColumn(label: Text('Catatan')),
            ],
            rows: services.map((svc) {
              final dateStr = DateFormat('dd MMM yyyy').format(
                svc.service.serviceDate,
              );
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      svc.plateNumber,
                      style: AppTypography.tableCell.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  DataCell(Text(
                    dateStr,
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
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
