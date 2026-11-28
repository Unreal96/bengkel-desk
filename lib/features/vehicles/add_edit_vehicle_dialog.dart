import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../database/app_database.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/app_text_field.dart';

/// Dialog for adding or editing a vehicle.
class AddEditVehicleDialog extends StatefulWidget {
  const AddEditVehicleDialog({super.key, this.vehicle});

  /// If provided, the dialog is in edit mode.
  final Vehicle? vehicle;

  bool get isEditing => vehicle != null;

  /// Show the dialog and return true if a vehicle was saved.
  static Future<bool?> show(BuildContext context, {Vehicle? vehicle}) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddEditVehicleDialog(vehicle: vehicle),
    );
  }

  @override
  State<AddEditVehicleDialog> createState() => _AddEditVehicleDialogState();
}

class _AddEditVehicleDialogState extends State<AddEditVehicleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _plateController;
  late final TextEditingController _typeController;
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _yearController;
  late final TextEditingController _colorController;
  late final TextEditingController _engineNumberController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _ownerPhoneController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    _plateController = TextEditingController(text: v?.plateNumber ?? '');
    _typeController = TextEditingController(text: v?.vehicleType ?? '');
    _brandController = TextEditingController(text: v?.brand ?? '');
    _modelController = TextEditingController(text: v?.model ?? '');
    _yearController = TextEditingController(
      text: v?.year?.toString() ?? '',
    );
    _colorController = TextEditingController(text: v?.color ?? '');
    _engineNumberController = TextEditingController(
      text: v?.engineNumber ?? '',
    );
    _ownerNameController = TextEditingController(text: v?.ownerName ?? '');
    _ownerPhoneController = TextEditingController(text: v?.ownerPhone ?? '');
  }

  @override
  void dispose() {
    _plateController.dispose();
    _typeController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _colorController.dispose();
    _engineNumberController.dispose();
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ─────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        widget.isEditing ? Icons.edit : Icons.add_circle,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      widget.isEditing
                          ? 'Edit Kendaraan'
                          : 'Tambah Kendaraan',
                      style: AppTypography.titleMedium,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(false),
                      splashRadius: 18,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 20),

                // ── Form Fields ────────────────────────────────
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        AppTextField(
                          controller: _plateController,
                          label: 'Plat Nomor *',
                          hintText: 'Contoh: B 1234 ABC',
                          prefixIcon: Icons.confirmation_number,
                          textCapitalization: TextCapitalization.characters,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Plat nomor wajib diisi.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _typeController,
                                label: 'Jenis Kendaraan',
                                hintText: 'Mobil / Truk',
                                prefixIcon: Icons.category,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: AppTextField(
                                controller: _brandController,
                                label: 'Merk',
                                hintText: 'Honda, Toyota, dll',
                                prefixIcon: Icons.branding_watermark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _modelController,
                                label: 'Model',
                                hintText: 'Avanza, Xenia dll',
                                prefixIcon: Icons.directions_car,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: AppTextField(
                                controller: _yearController,
                                label: 'Tahun',
                                hintText: '2024',
                                prefixIcon: Icons.calendar_today,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                validator: (value) {
                                  if (value != null && value.isNotEmpty) {
                                    final year = int.tryParse(value);
                                    if (year == null ||
                                        year < 1900 ||
                                        year > DateTime.now().year + 1) {
                                      return 'Tahun tidak valid.';
                                    }
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _colorController,
                          label: 'Warna',
                          hintText: 'Hitam, Putih, dll',
                          prefixIcon: Icons.palette,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _engineNumberController,
                          label: 'Nomor Mesin',
                          hintText: 'Opsional',
                          prefixIcon: Icons.pin_outlined,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _ownerNameController,
                                label: 'Nama Pemilik',
                                hintText: 'Nama lengkap',
                                prefixIcon: Icons.person,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: AppTextField(
                                controller: _ownerPhoneController,
                                label: 'Telepon Pemilik',
                                hintText: '08xxxxxxxxxx',
                                prefixIcon: Icons.phone,
                                keyboardType: TextInputType.phone,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // ── Actions ────────────────────────────────────
                Row(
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<VehicleProvider>();
    bool success;

    if (widget.isEditing) {
      final updated = widget.vehicle!.copyWith(
        plateNumber: _plateController.text.trim().toUpperCase(),
        vehicleType: drift.Value(_typeController.text.trim().isEmpty
            ? null
            : _typeController.text.trim()),
        brand: drift.Value(_brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim()),
        model: drift.Value(_modelController.text.trim().isEmpty
            ? null
            : _modelController.text.trim()),
        year: drift.Value(_yearController.text.isEmpty
            ? null
            : int.tryParse(_yearController.text)),
        color: drift.Value(_colorController.text.trim().isEmpty
            ? null
            : _colorController.text.trim()),
        engineNumber: drift.Value(_engineNumberController.text.trim().isEmpty
            ? null
            : _engineNumberController.text.trim()),
        ownerName: drift.Value(_ownerNameController.text.trim().isEmpty
            ? null
            : _ownerNameController.text.trim()),
        ownerPhone: drift.Value(_ownerPhoneController.text.trim().isEmpty
            ? null
            : _ownerPhoneController.text.trim()),
        updatedAt: DateTime.now(),
      );
      success = await provider.updateVehicle(updated);
    } else {
      final companion = VehiclesCompanion.insert(
        plateNumber: _plateController.text.trim().toUpperCase(),
        vehicleType: drift.Value(_typeController.text.trim().isEmpty
            ? null
            : _typeController.text.trim()),
        brand: drift.Value(_brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim()),
        model: drift.Value(_modelController.text.trim().isEmpty
            ? null
            : _modelController.text.trim()),
        year: drift.Value(_yearController.text.isEmpty
            ? null
            : int.tryParse(_yearController.text)),
        color: drift.Value(_colorController.text.trim().isEmpty
            ? null
            : _colorController.text.trim()),
        engineNumber: drift.Value(_engineNumberController.text.trim().isEmpty
            ? null
            : _engineNumberController.text.trim()),
        ownerName: drift.Value(_ownerNameController.text.trim().isEmpty
            ? null
            : _ownerNameController.text.trim()),
        ownerPhone: drift.Value(_ownerPhoneController.text.trim().isEmpty
            ? null
            : _ownerPhoneController.text.trim()),
      );
      success = await provider.addVehicle(companion);
    }

    setState(() => _isSaving = false);

    if (success && mounted) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing
              ? 'Kendaraan berhasil diperbarui.'
              : 'Kendaraan berhasil ditambahkan.'),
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
}
