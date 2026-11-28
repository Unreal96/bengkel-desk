import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_typography.dart';

/// Styled data table with pagination, consistent column headers,
/// and optional empty-state message.
///
/// Wraps Flutter's [DataTable] with app-consistent styling and
/// adds pagination controls at the bottom.
class AppDataTable extends StatelessWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.currentPage = 1,
    this.totalItems = 0,
    this.pageSize = AppConstants.paginationPageSize,
    this.onPageChanged,
    this.emptyMessage = 'Tidak ada data.',
    this.sortColumnIndex,
    this.sortAscending = true,
    this.onSort,
    this.showPagination = true,
  });

  final List<DataColumn> columns;
  final List<DataRow> rows;
  final int currentPage;
  final int totalItems;
  final int pageSize;
  final ValueChanged<int>? onPageChanged;
  final String emptyMessage;
  final int? sortColumnIndex;
  final bool sortAscending;
  final DataColumnSortCallback? onSort;
  final bool showPagination;

  int get _totalPages => (totalItems / pageSize).ceil().clamp(1, 999999);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Table ────────────────────────────────────────────────
        Expanded(
          child: rows.isEmpty
              ? _buildEmptyState()
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: columns,
                      rows: rows,
                      sortColumnIndex: sortColumnIndex,
                      sortAscending: sortAscending,
                      headingRowHeight: 48,
                      dataRowMinHeight: 44,
                      dataRowMaxHeight: 56,
                      columnSpacing: 24,
                      horizontalMargin: 16,
                      showCheckboxColumn: false,
                    ),
                  ),
                ),
        ),

        // ── Pagination ───────────────────────────────────────────
        if (showPagination && totalItems > pageSize) _buildPagination(),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 48,
            color: AppColors.textHint.withAlpha(128),
          ),
          const SizedBox(height: 12),
          Text(
            emptyMessage,
            style: AppTypography.bodyLarge.copyWith(
              color: AppColors.textHint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Menampilkan $_startItem–$_endItem dari $totalItems data',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                onPressed: currentPage > 1
                    ? () => onPageChanged?.call(currentPage - 1)
                    : null,
                tooltip: 'Halaman sebelumnya',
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
                  '$currentPage / $_totalPages',
                  style: AppTypography.label.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                onPressed: currentPage < _totalPages
                    ? () => onPageChanged?.call(currentPage + 1)
                    : null,
                tooltip: 'Halaman berikutnya',
                splashRadius: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }

  int get _startItem => ((currentPage - 1) * pageSize) + 1;
  int get _endItem => (currentPage * pageSize).clamp(1, totalItems);
}
