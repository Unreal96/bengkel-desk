import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';

/// Settings screen for app metadata, storage info, and CSV export.
///
/// Includes export CSV settings and uses the Provider + Repository structure.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, provider, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              if (provider.errorMessage != null)
                _buildMessage(
                  context,
                  message: provider.errorMessage!,
                  color: AppColors.danger,
                  icon: Icons.error_outline,
                ),
              if (provider.successMessage != null)
                _buildMessage(
                  context,
                  message: provider.successMessage!,
                  color: AppColors.success,
                  icon: Icons.check_circle_outline,
                ),
              _buildSummaryCards(provider),
              const SizedBox(height: 20),
              _buildExportSection(context, provider),
              const SizedBox(height: 20),
              _buildStorageSection(context, provider),
              const SizedBox(height: 20),
              _buildAboutSection(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pengaturan & Export',
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kelola export CSV dan lihat informasi aplikasi.',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.settings_suggest,
          size: 32,
          color: AppColors.primary,
        ),
      ],
    );
  }

  Widget _buildMessage(
    BuildContext context, {
    required String message,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(color: color),
            ),
          ),
          TextButton(
            onPressed: () => context.read<SettingsProvider>().clearMessages(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(SettingsProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _InfoCard(
            title: 'Total Kendaraan',
            value: provider.vehicleCount.toString(),
            icon: Icons.directions_car,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _InfoCard(
            title: 'Total Servis',
            value: provider.serviceCount.toString(),
            icon: Icons.build,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _buildExportSection(
    BuildContext context,
    SettingsProvider provider,
  ) {
    return _SectionCard(
      title: 'Export CSV',
      subtitle:
          'Export data kendaraan, servis, dan item servis ke folder data/exports/.',
      leadingIcon: Icons.file_download_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PathTile(
            label: 'Folder Export',
            path: provider.exportFolderPath,
            icon: Icons.folder_zip_outlined,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              PrimaryButton(
                label: 'Export Semua CSV',
                icon: Icons.download,
                isLoading: provider.isExporting,
                onPressed: () => _exportCsv(context, provider),
              ),
              SecondaryButton(
                label: 'Buka Folder Export',
                icon: Icons.folder_open,
                onPressed:
                    provider.isExporting ? null : provider.openExportFolder,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'File yang dibuat: kendaraan, servis, dan item-servis dengan timestamp unik.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textHint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageSection(
    BuildContext context,
    SettingsProvider provider,
  ) {
    return _SectionCard(
      title: 'Lokasi Data',
      subtitle: 'Semua data aplikasi disimpan lokal agar tetap portable.',
      leadingIcon: Icons.storage_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PathTile(
            label: 'Folder Data',
            path: provider.dataFolderPath,
            icon: Icons.folder_outlined,
          ),
          const SizedBox(height: 16),
          SecondaryButton(
            label: 'Buka Folder Data',
            icon: Icons.folder_open,
            onPressed: provider.openDataFolder,
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection() {
    return _SectionCard(
      title: 'Informasi Aplikasi',
      subtitle: 'Metadata aplikasi sesuai spesifikasi proyek.',
      leadingIcon: Icons.info_outline,
      child: Column(
        children: const [
          _MetaRow(
            label: 'Nama Aplikasi',
            value: AppConstants.appName,
          ),
          SizedBox(height: 12),
          _MetaRow(
            label: 'Versi',
            value: AppConstants.appVersion,
          ),
          SizedBox(height: 12),
          _MetaRow(
            label: 'Deskripsi',
            value: AppConstants.appDescription,
          ),
        ],
      ),
    );
  }

  Future<void> _exportCsv(
    BuildContext context,
    SettingsProvider provider,
  ) async {
    final success = await provider.exportAllCsv();
    if (!success || !context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export CSV selesai. File tersimpan di folder export.'),
        backgroundColor: AppColors.success,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.leadingIcon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData leadingIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    leadingIcon,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PathTile extends StatelessWidget {
  const _PathTile({
    required this.label,
    required this.path,
    required this.icon,
  });

  final String label;
  final String path;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  path,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
