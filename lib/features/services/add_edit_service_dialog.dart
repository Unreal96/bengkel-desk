import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../database/app_database.dart';
import '../../providers/service_provider.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';

/// Mutable item row model for the dynamic items list.
class _ItemRow {
  _ItemRow({this.jobName = '', this.quantity = 1, this.price = 0});

  String jobName;
  int quantity;
  double price;

  double get subtotal => quantity * price;
}

/// Dialog for adding or editing a service with dynamic items.
///
/// Form tambah/edit servis — pilih kendaraan,
/// tanggal, mekanik, catatan. Dynamic item list with auto-sum.
class AddEditServiceDialog extends StatefulWidget {
  const AddEditServiceDialog({
    super.key,
    this.service,
    this.existingItems,
    this.preselectedVehicleId,
  });

  final Service? service;
  final List<ServiceItem>? existingItems;
  final int? preselectedVehicleId;

  bool get isEditing => service != null;

  static Future<bool?> show(
    BuildContext context, {
    Service? service,
    List<ServiceItem>? existingItems,
    int? preselectedVehicleId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddEditServiceDialog(
        service: service,
        existingItems: existingItems,
        preselectedVehicleId: preselectedVehicleId,
      ),
    );
  }

  @override
  State<AddEditServiceDialog> createState() => _AddEditServiceDialogState();
}

class _AddEditServiceDialogState extends State<AddEditServiceDialog> {
  final _formKey = GlobalKey<FormState>();
  int? _selectedVehicleId;
  late DateTime _serviceDate;
  late final TextEditingController _mechanicController;
  late final TextEditingController _notesController;
  final List<_ItemRow> _items = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    _selectedVehicleId =
        s?.vehicleId ?? widget.preselectedVehicleId;
    _serviceDate = s?.serviceDate ?? DateTime.now();
    _mechanicController = TextEditingController(text: s?.mechanic ?? '');
    _notesController = TextEditingController(text: s?.notes ?? '');

    if (widget.existingItems != null && widget.existingItems!.isNotEmpty) {
      for (final item in widget.existingItems!) {
        _items.add(_ItemRow(
          jobName: item.jobName,
          quantity: item.quantity,
          price: item.price,
        ));
      }
    } else {
      _items.add(_ItemRow());
    }
  }

  @override
  void dispose() {
    _mechanicController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _totalCost =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ServiceProvider>();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ─────────────────────────────────────
                _buildHeader(),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // ── Form ───────────────────────────────────────
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Vehicle + Date row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _buildVehicleDropdown(provider),
                            ),
                            const SizedBox(width: 16),
                            Expanded(child: _buildDatePicker()),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Mechanic + Notes
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _mechanicController,
                                label: 'Mekanik',
                                hintText: 'Nama mekanik',
                                prefixIcon: Icons.engineering,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: AppTextField(
                                controller: _notesController,
                                label: 'Catatan',
                                hintText: 'Catatan tambahan',
                                prefixIcon: Icons.notes,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ── Items section ──────────────────────
                        _buildItemsSection(),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // ── Footer ─────────────────────────────────────
                _buildFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.success.withAlpha(25),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            widget.isEditing ? Icons.edit : Icons.build_circle,
            color: AppColors.success,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          widget.isEditing ? 'Edit Servis' : 'Tambah Servis',
          style: AppTypography.titleMedium,
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => Navigator.of(context).pop(false),
          splashRadius: 18,
        ),
      ],
    );
  }

  Widget _buildVehicleDropdown(ServiceProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Kendaraan *',
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          initialValue: _selectedVehicleId,
          isExpanded: true,
          decoration: const InputDecoration(
            hintText: 'Pilih kendaraan',
            prefixIcon: Icon(Icons.directions_car, size: 20),
            isDense: true,
          ),
          items: provider.vehicles.map((v) {
            final label = '${v.plateNumber}'
                '${v.brand != null ? ' — ${v.brand}' : ''}'
                '${v.model != null ? ' ${v.model}' : ''}';
            return DropdownMenuItem(value: v.id, child: Text(label));
          }).toList(),
          onChanged: (id) => setState(() => _selectedVehicleId = id),
          validator: (value) {
            if (value == null) return 'Pilih kendaraan.';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Tanggal Servis',
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(8),
          child: InputDecorator(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.calendar_today, size: 20),
              isDense: true,
            ),
            child: Text(
              DateFormat('dd MMM yyyy').format(_serviceDate),
              style: AppTypography.bodyLarge,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _serviceDate = picked);
    }
  }

  Widget _buildItemsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Item Servis',
              style: AppTypography.label.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(() => _items.add(_ItemRow()));
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Item'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Column headers
        Row(
          children: [
            Expanded(
              flex: 4,
              child: Text('Nama Pekerjaan',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textHint)),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 70,
              child: Text('Qty',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textHint)),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 120,
              child: Text('Harga',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textHint)),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 100,
              child: Text('Subtotal',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textHint),
                  textAlign: TextAlign.right),
            ),
            const SizedBox(width: 36),
          ],
        ),
        const SizedBox(height: 4),

        // Item rows
        ...List.generate(_items.length, (index) {
          return _buildItemRow(index);
        }),

        const SizedBox(height: 12),

        // Total
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'TOTAL:',
                style: AppTypography.label.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                _formatCurrency(_totalCost),
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemRow(int index) {
    final item = _items[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Job name
          Expanded(
            flex: 4,
            child: TextFormField(
              initialValue: item.jobName,
              decoration: const InputDecoration(
                hintText: 'Nama pekerjaan / sparepart',
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              onChanged: (v) => item.jobName = v,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                return null;
              },
            ),
          ),
          const SizedBox(width: 8),

          // Quantity
          SizedBox(
            width: 70,
            child: TextFormField(
              initialValue: item.quantity.toString(),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) {
                setState(() {
                  item.quantity = int.tryParse(v) ?? 1;
                });
              },
            ),
          ),
          const SizedBox(width: 8),

          // Price
          SizedBox(
            width: 120,
            child: TextFormField(
              initialValue: item.price > 0 ? item.price.toStringAsFixed(0) : '',
              decoration: const InputDecoration(
                hintText: '0',
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) {
                setState(() {
                  item.price = double.tryParse(v) ?? 0;
                });
              },
            ),
          ),
          const SizedBox(width: 8),

          // Subtotal (read-only)
          SizedBox(
            width: 100,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _formatCurrency(item.subtotal),
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ),

          // Delete button
          SizedBox(
            width: 36,
            child: _items.length > 1
                ? IconButton(
                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                    color: AppColors.danger,
                    onPressed: () {
                      setState(() => _items.removeAt(index));
                    },
                    splashRadius: 16,
                    padding: EdgeInsets.zero,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SecondaryButton(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        const SizedBox(width: 12),
        PrimaryButton(
          label: widget.isEditing ? 'Simpan' : 'Tambah',
          icon: widget.isEditing ? Icons.save : Icons.add,
          isLoading: _isSaving,
          onPressed: _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVehicleId == null) return;

    setState(() => _isSaving = true);

    final provider = context.read<ServiceProvider>();
    final itemCompanions = _items.map((item) {
      return ServiceItemsCompanion(
        jobName: drift.Value(item.jobName.trim()),
        quantity: drift.Value(item.quantity),
        price: drift.Value(item.price),
      );
    }).toList();

    bool success;

    if (widget.isEditing) {
      final updated = widget.service!.copyWith(
        vehicleId: _selectedVehicleId!,
        serviceDate: _serviceDate,
        mechanic: drift.Value(_mechanicController.text.trim().isEmpty
            ? null
            : _mechanicController.text.trim()),
        notes: drift.Value(_notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim()),
        updatedAt: DateTime.now(),
      );
      success = await provider.updateService(
        service: updated,
        items: itemCompanions,
      );
    } else {
      final companion = ServicesCompanion(
        vehicleId: drift.Value(_selectedVehicleId!),
        serviceDate: drift.Value(_serviceDate),
        mechanic: drift.Value(_mechanicController.text.trim().isEmpty
            ? null
            : _mechanicController.text.trim()),
        notes: drift.Value(_notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim()),
      );
      success = await provider.addService(
        service: companion,
        items: itemCompanions,
      );
    }

    setState(() => _isSaving = false);

    if (success && mounted) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing
              ? 'Servis berhasil diperbarui.'
              : 'Servis berhasil ditambahkan.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Terjadi kesalahan.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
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
