import 'package:dio/dio.dart';

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/create_purchase_order.dart';
import '../providers/purchase_order_provider.dart';

import 'package:material_ui/material_ui.dart';

class CreatePurchaseOrderDialog extends ConsumerStatefulWidget {
  const CreatePurchaseOrderDialog({super.key});

  @override
  ConsumerState<CreatePurchaseOrderDialog> createState() =>
      _CreatePurchaseOrderDialogState();
}

class _PurchaseOrderItemInput {
  String? brand;

  final matCodeController = TextEditingController();
  final descriptionController = TextEditingController();
  final qtyController = TextEditingController();

  void dispose() {
    matCodeController.dispose();
    descriptionController.dispose();
    qtyController.dispose();
  }
}

class _CreatePurchaseOrderDialogState
    extends ConsumerState<CreatePurchaseOrderDialog> {
  final _formKey = GlobalKey<FormState>();

  bool _isSaving = false;
  bool _hasUncertainSave = false;

  CreatePurchaseOrder? _pendingOrder;

  final _supplierController = TextEditingController();
  final _costController = TextEditingController();
  final _remarksController = TextEditingController();

  DateTime _orderDate = DateTime.now();

  final List<_PurchaseOrderItemInput> _items = [_PurchaseOrderItemInput()];

  static const _brands = [
    'ALOHA',
    'GOLDRAGS',
    'ULTIMA',
    'MARUTI',
    'SUPREMO',
    'JAPAN',
  ];

  static const primaryBlue = Color(0xFF2563EB);

  int get _totalQty {
    return _items.fold(
      0,
      (total, item) => total + (int.tryParse(item.qtyController.text) ?? 0),
    );
  }

  @override
  void dispose() {
    _supplierController.dispose();
    _costController.dispose();
    _remarksController.dispose();

    for (final item in _items) {
      item.dispose();
    }

    super.dispose();
  }

  void _addItem() {
    setState(() {
      _items.add(_PurchaseOrderItemInput());
    });
  }

  void _removeItem(int index) {
    if (_items.length == 1) return;

    setState(() {
      final item = _items.removeAt(index);
      item.dispose();
    });
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _orderDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(9999, 12, 31),
    );

    if (selectedDate != null && mounted) {
      setState(() {
        _orderDate = selectedDate;
      });
    }
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  String? _requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }

    return null;
  }

  String? _validateQty(String? value) {
    final qty = int.tryParse(value?.trim() ?? '');

    if (qty == null || qty <= 0) {
      return 'Invalid QTY';
    }

    return null;
  }

  String? _validateCost(String? value) {
    final cost = double.tryParse(value?.trim() ?? '');

    if (cost == null || !cost.isFinite || cost < 0) {
      return 'Invalid purchase cost';
    }

    return null;
  }

  String _generateRequestId() {
    final random = Random.secure();

    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();

    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  bool _isConfirmedRejection(Object error) {
    if (error is! DioException) {
      return false;
    }

    final statusCode = error.response?.statusCode;

    return error.type == DioExceptionType.badResponse &&
        const [400, 403, 422].contains(statusCode);
  }

  Future<void> _savePurchaseOrder() async {
    if (_isSaving) return;

    if (_pendingOrder == null) {
      if (!(_formKey.currentState?.validate() ?? false)) {
        return;
      }

      _pendingOrder = CreatePurchaseOrder(
        requestId: _generateRequestId(),
        supplierName: _supplierController.text.trim(),
        orderDate: _orderDate,
        totalPurchaseCost: double.parse(_costController.text.trim()),
        items: _items.map((item) {
          return CreatePurchaseOrderItem(
            brand: item.brand!,
            matCode: item.matCodeController.text.trim(),
            description: item.descriptionController.text.trim(),
            qtyOrdered: int.parse(item.qtyController.text.trim()),
          );
        }).toList(),
        remarks: _remarksController.text.trim().isEmpty
            ? null
            : _remarksController.text.trim(),
      );
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final repository = ref.read(purchaseOrderRepositoryProvider);

      final poNumber = await repository.createPurchaseOrder(_pendingOrder!);

      if (!mounted) return;

      Navigator.of(context).pop(poNumber);
    } catch (error) {
  if (!mounted) return;

  final canEdit =
      !_hasUncertainSave &&
      _isConfirmedRejection(error);

  setState(() {
    _isSaving = false;

    if (canEdit) {
      _pendingOrder = null;
    } else {
      _hasUncertainSave = true;
    }
  });

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        canEdit
            ? 'Purchase order rejected. Review your details and try again.'
            : 'Save result unconfirmed. Retry using the same purchase order.',
      ),
      backgroundColor: Colors.red,
    ),
  );
}
}

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      isDense: true,
    );
  }

  Widget _buildItemRow(int index) {
    final item = _items[index];

    return Padding(
      key: ObjectKey(item),
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              initialValue: item.brand ?? '',
              isExpanded: true,
              decoration: _decoration('Brand'),
              items: [
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('Select Brand'),
                ),
                ..._brands.map((brand) {
                  return DropdownMenuItem<String>(
                    value: brand,
                    child: Text(brand),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  item.brand = value == '' ? null : value;
                });
              },
              validator: _requiredField,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: item.matCodeController,
              decoration: _decoration('Mat Code'),
              validator: _requiredField,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: TextFormField(
              controller: item.descriptionController,
              decoration: _decoration('Description'),
              validator: _requiredField,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: TextFormField(
              controller: item.qtyController,
              decoration: _decoration('QTY'),
              keyboardType: TextInputType.number,
              validator: _validateQty,
              onChanged: (_) => setState(() {}),
            ),
          ),
          IconButton(
            tooltip: 'Remove Item',
            onPressed: _items.length > 1 ? () => _removeItem(index) : null,
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _pendingOrder == null,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        title: const Text('Create Purchase Order'),
        content: SizedBox(
          width: 950,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: AbsorbPointer(
                absorbing: _pendingOrder != null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'PO Number',
                              border: OutlineInputBorder(),
                            ),
                            child: Text('Auto-generated upon save'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _selectDate,
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(
                              'Order Date: '
                              '${_formatDate(_orderDate)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _supplierController,
                      decoration: _decoration('Supplier Name *'),
                      validator: _requiredField,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Purchase Order Items',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _addItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Item'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(_items.length, _buildItemRow),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total QTY Ordered',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text(
                            _totalQty.toString(),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _costController,
                      decoration: _decoration(
                        'Total Purchase Cost (Owner Only) *',
                      ).copyWith(prefixText: '₱ '),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: _validateCost,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _remarksController,
                      decoration: _decoration('Remarks (Optional)'),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _pendingOrder != null
                ? null
                : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: _isSaving ? null : _savePurchaseOrder,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _isSaving
                  ? 'Saving...'
                  : _pendingOrder != null
                  ? 'Retry Save'
                  : 'Save Purchase Order',
            ),
          ),
        ],
      ),
    );
  }
}
