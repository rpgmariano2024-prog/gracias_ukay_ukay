import 'package:dio/dio.dart';

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/create_purchase_order.dart';
import '../providers/purchase_order_provider.dart';
import '../../../brand_master/presentation/providers/brand_provider.dart';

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

  List<String> get _brands {
    final data = ref.read(activeBrandsProvider).asData?.value;

    return data?.map((brand) => brand.brandName).toList(growable: false)
        ?? const <String>[];
  }

  List<DropdownMenuItem<String>> _brandOptions(String selected) {
    final active = _brands;

    return [
      if (selected.isNotEmpty && !active.contains(selected))
        DropdownMenuItem<String>(
          value: selected,
          enabled: false,
          child: Text(selected, overflow: TextOverflow.ellipsis),
        ),
      ...active.map((name) => DropdownMenuItem<String>(
        value: name,
        child: Text(name, overflow: TextOverflow.ellipsis),
      )),
    ];
  }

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

      final brandState = ref.read(activeBrandsProvider);

      if (brandState.isLoading ||
          brandState.hasError ||
          _items.any((item) => !_brands.contains(item.brand))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Select an active brand for every item.'),
          ),
        );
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

      final canEdit = !_hasUncertainSave && _isConfirmedRejection(error);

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

  // ==================================================
  // COMPACT FORM STYLING
  // ==================================================

  static const _fieldStyle = TextStyle(fontSize: 13, color: Color(0xFF1E293B));

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 12),
      errorStyle: const TextStyle(fontSize: 11),
      border: const OutlineInputBorder(),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    );
  }

  // ==================================================
  // PURCHASE ORDER HEADER
  // ==================================================

  Widget _buildHeaderFields(bool narrow) {
    final number = InputDecorator(
      decoration: _decoration('PO Number'),
      child: const Text(
        'Auto-generated upon save',
        style: _fieldStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    final date = OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      onPressed: _selectDate,
      icon: const Icon(Icons.calendar_today_outlined, size: 16),
      label: Text(
        'Order Date: ${_formatDate(_orderDate)}',
        style: const TextStyle(fontSize: 12),
      ),
    );

    final supplier = TextFormField(
      controller: _supplierController,
      style: _fieldStyle,
      decoration: _decoration('Supplier Name *'),
      validator: _requiredField,
    );

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          number,
          const SizedBox(height: 8),
          date,
          const SizedBox(height: 8),
          supplier,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: number),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: date),
        const SizedBox(width: 8),
        Expanded(flex: 5, child: supplier),
      ],
    );
  }

  // ==================================================
  // COMPACT ITEM ROW
  // ==================================================

  Widget _buildItemRow(int index, bool narrow) {
    final item = _items[index];

    final brand = DropdownButtonFormField<String>(
      initialValue: item.brand ?? '',
      isExpanded: true,
      style: _fieldStyle,
      decoration: _decoration('Brand'),
      items: [
        const DropdownMenuItem<String>(value: '', child: Text('Select Brand')),
        ..._brandOptions(item.brand ?? ''),
      ],
      onChanged: (value) {
        setState(() {
          item.brand = value == '' ? null : value;
        });
      },
      validator: _requiredField,
    );

    final matCode = TextFormField(
      controller: item.matCodeController,
      style: _fieldStyle,
      decoration: _decoration('Mat Code'),
      validator: _requiredField,
    );

    final description = TextFormField(
      controller: item.descriptionController,
      style: _fieldStyle,
      decoration: _decoration('Description'),
      validator: _requiredField,
    );

    final qty = TextFormField(
      controller: item.qtyController,
      style: _fieldStyle,
      decoration: _decoration('QTY'),
      keyboardType: TextInputType.number,
      validator: _validateQty,
      onChanged: (_) => setState(() {}),
    );

    final remove = IconButton(
      tooltip: 'Remove Item',
      visualDensity: VisualDensity.compact,
      onPressed: _items.length > 1 ? () => _removeItem(index) : null,
      icon: const Icon(Icons.delete_outline, size: 18),
      color: Colors.red,
    );

    return Padding(
      key: ObjectKey(item),
      padding: const EdgeInsets.only(bottom: 8),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: brand),
                    const SizedBox(width: 8),
                    Expanded(child: matCode),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: description),
                    const SizedBox(width: 8),
                    Expanded(child: qty),
                    remove,
                  ],
                ),
                const Divider(height: 12),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: brand),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: matCode),
                const SizedBox(width: 8),
                Expanded(flex: 5, child: description),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: qty),
                remove,
              ],
            ),
    );
  }

  // ==================================================
  // COMPACT TOTALS AND REMARKS
  // ==================================================

  Widget _buildTotals(bool narrow) {
    final total = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Total QTY Ordered',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _totalQty.toString(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
        ],
      ),
    );

    final cost = TextFormField(
      controller: _costController,
      style: _fieldStyle,
      decoration: _decoration('Total Purchase Cost (Owner Only) *')
          .copyWith(prefixText: '₱ '),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: _validateCost,
    );

    final remarks = TextFormField(
      controller: _remarksController,
      style: _fieldStyle,
      decoration: _decoration('Remarks (Optional)'),
      minLines: 1,
      maxLines: 3,
    );

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          total,
          const SizedBox(height: 8),
          cost,
          const SizedBox(height: 8),
          remarks,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: total),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: cost),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: remarks),
      ],
    );
  }

  // ==================================================
  // COMPACT DIALOG
  // ==================================================

  @override
  Widget build(BuildContext context) {
    final brandState = ref.watch(activeBrandsProvider);
    return PopScope(
      canPop: _pendingOrder == null,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,

        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),

        titlePadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),

        contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),

        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),

        title: const Text(
          'Create Purchase Order',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),

        content: SizedBox(
          width: 950,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: AbsorbPointer(
                absorbing: _pendingOrder != null,

                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 760;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,

                      children: [
                        if (brandState.isLoading)
                          const LinearProgressIndicator(minHeight: 2),
                        if (brandState.hasError)
                          TextButton.icon(
                            onPressed: () => ref.invalidate(activeBrandsProvider),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Unable to load brands. Retry'),
                          ),
                        if (brandState.asData?.value.isEmpty == true)
                          const Text('No active brands available.'),
                        _buildHeaderFields(narrow),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Purchase Order Items',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),

                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: _addItem,
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Item'),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        for (var index = 0; index < _items.length; index++)
                          _buildItemRow(index, narrow),

                        const Divider(height: 10),

                        _buildTotals(narrow),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),

        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),

            onPressed: _pendingOrder != null
                ? null
                : () => Navigator.of(context).pop(),

            child: const Text('Cancel'),
          ),

          FilledButton.icon(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),

            onPressed: _isSaving ? null : _savePurchaseOrder,

            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined, size: 18),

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
