import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/backup_provider.dart';
import '../../repositories/backup_repository.dart';
import '../../widgets/dialogs/confirm_dialog.dart';
import '../../widgets/primary_button.dart';

/// Backup & Restore screen.
///
/// List backup files, Create Backup, Restore (confirm), Delete.
/// Auto-backup before restore. File size + timestamp info.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BackupProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            _buildToolbar(context, provider),

            if (provider.errorMessage != null)
              _buildMessage(
                provider.errorMessage!,
                AppColors.danger,
                Icons.error_outline,
              ),
            if (provider.successMessage != null)
              _buildMessage(
                provider.successMessage!,
                AppColors.success,
                Icons.check_circle_outline,
              ),

            Expanded(
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : provider.backups.isEmpty
                      ? _buildEmptyState(context, provider)
                      : _buildBackupList(context, provider),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolbar(BuildContext context, BackupProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.textHint),
          const SizedBox(width: 8),
          Text(
            'Backup disimpan di folder data/backups/ di samping aplikasi.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: provider.isProcessing ? null : provider.loadBackups,
            tooltip: 'Refresh',
            splashRadius: 18,
          ),
          const SizedBox(width: 8),
          PrimaryButton(
            label: 'Buat Backup',
            icon: Icons.backup,
            isLoading: provider.isProcessing,
            onPressed: () => _createBackup(context, provider),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(String message, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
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
        ],
      ),
    );
  }

  Widget _buildBackupList(BuildContext context, BackupProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      itemCount: provider.backups.length,
      itemBuilder: (context, index) {
        final backup = provider.backups[index];
        final modified =
            DateFormat('dd MMM yyyy, HH:mm').format(backup.createdAt);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storage,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        backup.fileName,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.access_time,
                              size: 14, color: AppColors.textHint),
                          const SizedBox(width: 4),
                          Text(
                            modified,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textHint,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Icon(Icons.data_usage,
                              size: 14, color: AppColors.textHint),
                          const SizedBox(width: 4),
                          Text(
                            backup.formattedSize,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.restore, size: 20),
                  color: AppColors.warning,
                  onPressed: provider.isProcessing
                      ? null
                      : () => _restoreBackup(context, provider, backup),
                  tooltip: 'Restore',
                  splashRadius: 18,
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  color: AppColors.danger,
                  onPressed: provider.isProcessing
                      ? null
                      : () => _deleteBackup(context, provider, backup),
                  tooltip: 'Hapus',
                  splashRadius: 18,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, BackupProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.backup_outlined,
            size: 64,
            color: AppColors.textHint.withAlpha(100),
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada backup.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.textHint),
          ),
          const SizedBox(height: 8),
          Text(
            'Buat backup pertama untuk mengamankan data.',
            style:
                AppTypography.bodySmall.copyWith(color: AppColors.textHint),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Buat Backup Pertama',
            icon: Icons.backup,
            onPressed: () => _createBackup(context, provider),
          ),
        ],
      ),
    );
  }

  Future<void> _createBackup(
      BuildContext context, BackupProvider provider) async {
    provider.clearMessages();
    final success = await provider.createBackup();
    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup berhasil dibuat.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _restoreBackup(
    BuildContext context,
    BackupProvider provider,
    BackupInfo backup,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Restore Database',
      message:
          'Yakin ingin me-restore dari "${backup.fileName}"?\n\n'
          'Database saat ini akan di-backup otomatis sebelum restore.\n'
          'Aplikasi perlu di-restart setelah restore.',
      confirmLabel: 'Restore',
      isDanger: true,
      icon: Icons.restore,
    );

    if (confirmed && context.mounted) {
      provider.clearMessages();
      final success = await provider.restoreBackup(backup.filePath);
      if (success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Restore berhasil. Restart aplikasi untuk menerapkan.'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _deleteBackup(
    BuildContext context,
    BackupProvider provider,
    BackupInfo backup,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Hapus Backup',
      message: 'Yakin ingin menghapus backup "${backup.fileName}"?\n'
          'File backup yang dihapus tidak dapat dikembalikan.',
      confirmLabel: 'Hapus',
      isDanger: true,
    );

    if (confirmed && context.mounted) {
      provider.clearMessages();
      await provider.deleteBackup(backup.filePath);
    }
  }
}
