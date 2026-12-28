import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/brand.dart';
import '../providers/brand_provider.dart';

class BrandFormDialog extends ConsumerStatefulWidget {
  final Brand? brand;

  const BrandFormDialog({super.key, this.brand});

  @override
  ConsumerState<BrandFormDialog> createState() => _BrandFormDialogState();
}

class _BrandFormDialogState extends ConsumerState<BrandFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _prefixController;

  late bool _isActive;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.brand != null;
  bool get _canEditName => widget.brand?.canEditName ?? true;
  bool get _canEditPrefix => widget.brand?.canEditPrefix ?? true;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.brand?.brandName ?? '',
    );

    _prefixController = TextEditingController(
      text: widget.brand?.brandPrefix ?? '',
    );

    _isActive = widget.brand?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _prefixController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty || name.length > 100) {
      return 'Enter a valid brand name.';
    }

    return null;
  }

  String? _validatePrefix(String? value) {
    final prefix = value?.trim().toUpperCase() ?? '';

    if (!RegExp(r'^[A-Z]{2,5}$').hasMatch(prefix)) {
      return 'Enter 2 to 5 letters.';
    }

    return null;
  }

  String _saveError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map) {
        if (data['code'] == '23505') {
          return 'Brand name or prefix already exists.';
        }

        if (data['message'] ==
            'Brand name and prefix cannot be changed after use.') {
          return 'Brand name and prefix cannot be changed after use.';
        }

        if (data['code'] == '42501') {
          return 'Owner access required.';
        }
      }
    }

    return 'Unable to confirm save. Refresh the brand list before retrying.';
  }

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(brandControllerProvider.notifier)
          .saveBrand(
            brandId: widget.brand?.id,
            brandName: _nameController.text,
            brandPrefix: _prefixController.text,
            isActive: _isActive,
          );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = _saveError(error);
      });
    }
  }

  InputDecoration _decoration(String label, {bool locked = false}) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      suffixIcon: locked ? const Icon(Icons.lock_outline, size: 18) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titlePadding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
        contentPadding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
        actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 12),

        title: Text(
          _isEditing ? 'Edit Brand' : 'Add Brand',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),

        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _nameController,
                    enabled: !_isSaving,
                    readOnly: !_canEditName,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _decoration(
                      'Brand Name *',
                      locked: !_canEditName,
                    ),
                    validator: _validateName,
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _prefixController,
                    enabled: !_isSaving,
                    readOnly: !_canEditPrefix,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _decoration(
                      'Brand Prefix * (2–5 letters)',
                      locked: !_canEditPrefix,
                    ),
                    validator: _validatePrefix,
                  ),

                  if (!_canEditName || !_canEditPrefix) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Brand identity is locked because it is already in use.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],

                  if (_isEditing) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isActive ? 'Status: Active' : 'Status: Inactive',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Switch(
                          value: _isActive,
                          onChanged: _isSaving
                              ? null
                              : (value) {
                                  setState(() => _isActive = value);
                                },
                        ),
                      ],
                    ),

                    if (!_isActive)
                      const Text(
                        'Inactive brands cannot be selected in new purchase orders.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                  ],

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        actions: [
          OutlinedButton(
            onPressed: _isSaving
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),

          FilledButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: Text(_isSaving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    );
  }
}
