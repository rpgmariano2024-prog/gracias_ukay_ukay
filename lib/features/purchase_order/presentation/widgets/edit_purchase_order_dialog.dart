import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/purchase_order_details.dart';
import '../../domain/entities/create_purchase_order.dart';
import '../../domain/entities/edit_purchase_order.dart';
import '../../domain/entities/edit_purchase_order_items.dart';
import '../../domain/entities/correct_receiving.dart';
import '../providers/purchase_order_provider.dart';
import '../../../brand_master/presentation/providers/brand_provider.dart';

class EditPurchaseOrderDialog extends ConsumerStatefulWidget {
  final PurchaseOrderDetails details;

  const EditPurchaseOrderDialog({super.key, required this.details});

  @override
  ConsumerState<EditPurchaseOrderDialog> createState() =>
      _EditPurchaseOrderDialogState();
}

class _EditItem {
  final String? id;
  final int originalReceived;

  String brand;

  final TextEditingController matCode;
  final TextEditingController description;
  final TextEditingController ordered;
  final TextEditingController received;

  final Set<String> selectedBales = {};

  _EditItem({
    this.id,
    this.brand = '',
    String mat = '',
    String desc = '',
    int qtyOrdered = 0,
    this.originalReceived = 0,
  }) : matCode = TextEditingController(text: mat),
       description = TextEditingController(text: desc),
       ordered = TextEditingController(
         text: qtyOrdered == 0 ? '' : qtyOrdered.toString(),
       ),
       received = TextEditingController(text: originalReceived.toString());

  void dispose() {
    matCode.dispose();
    description.dispose();
    ordered.dispose();
    received.dispose();
  }
}

class _EditPurchaseOrderDialogState
    extends ConsumerState<EditPurchaseOrderDialog> {
  static const primaryBlue = Color(0xFF2563EB);

  List<String> get brands {
    final data = ref.read(activeBrandsProvider).asData?.value;

    return data?.map((brand) => brand.brandName).toList(growable: false)
        ?? const <String>[];
  }

  List<DropdownMenuItem<String>> _brandOptions(String selected) {
    final active = brands;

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

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _supplier;
  late final TextEditingController _cost;
  late final TextEditingController _remarks;

  late final List<_EditItem> _items;

  final List<_EditItem> _removedItems = [];

  final List<Future<void> Function()> _pendingOperations = [];

  bool _isSaving = false;
  bool _refreshRequired = false;
  int _completedOperations = 0;

  bool get _hasReceiving => widget.details.hasReceivingHistory;

  bool get _locked =>
      _isSaving || _pendingOperations.isNotEmpty || _refreshRequired;

  int get _totalOrdered => _items.fold(
    0,
    (sum, item) => sum + (int.tryParse(item.ordered.text) ?? 0),
  );

  int get _totalReceived => _items.fold(
    0,
    (sum, item) => sum + (int.tryParse(item.received.text) ?? 0),
  );

  @override
  void initState() {
    super.initState();

    final order = widget.details.order;

    _supplier = TextEditingController(text: order.supplierName);

    _cost = TextEditingController(
      text: order.totalPurchaseCost?.toStringAsFixed(2) ?? '',
    );

    _remarks = TextEditingController(text: order.remarks ?? '');

    _items = widget.details.items.map((item) {
      return _EditItem(
        id: item.id,
        brand: item.brand,
        mat: item.matCode,
        desc: item.description,
        qtyOrdered: item.qtyOrdered!,
        originalReceived: item.qtyReceived,
      );
    }).toList();
  }

  @override
  void dispose() {
    _supplier.dispose();
    _cost.dispose();
    _remarks.dispose();

    for (final item in [..._items, ..._removedItems]) {
      item.dispose();
    }

    super.dispose();
  }

  String _requestId() {
    final random = Random.secure();

    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  String _formatDate(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  InputDecoration _decoration(String label, {bool locked = false}) {
    return InputDecoration(
      labelText: label.isEmpty ? null : label,
      border: const OutlineInputBorder(),
      isDense: true,
      filled: true,
      fillColor: locked ? const Color(0xFFF1F5F9) : Colors.white,
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: locked ? const Color(0xFFCBD5E1) : primaryBlue,
        ),
      ),
    );
  }

  String? _requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }

    return null;
  }

  String? _validateOrdered(String? value) {
    final qty = int.tryParse(value?.trim() ?? '');

    if (qty == null || qty <= 0) {
      return 'Invalid QTY';
    }

    return null;
  }

  String? _validateReceived(String? value, _EditItem item) {
    final qty = int.tryParse(value?.trim() ?? '');

    if (qty == null || qty < 0) {
      return 'Invalid QTY';
    }

    if (qty - item.originalReceived > 10000) {
      return 'Limit exceeded';
    }

    return null;
  }

  String? _validateCost(String? value) {
    final cost = double.tryParse(value?.trim() ?? '');

    if (cost == null || !cost.isFinite || cost < 0) {
      return 'Invalid cost';
    }

    return null;
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
      ),
    );
  }

  void _addItem() {
    setState(() {
      _items.add(_EditItem());
    });
  }

  void _removeItem(_EditItem item) {
    if (_items.length <= 1) return;

    setState(() {
      _items.remove(item);
      _removedItems.add(item);
    });
  }

  bool _orderedItemsChanged() {
    final original = widget.details.items;

    if (_items.length != original.length) {
      return true;
    }

    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final old = original[i];

      if (item.id != old.id ||
          item.brand != old.brand ||
          item.matCode.text.trim().toUpperCase() != old.matCode ||
          item.description.text.trim() != old.description ||
          int.tryParse(item.ordered.text) != old.qtyOrdered) {
        return true;
      }
    }

    return false;
  }

  bool _prepareOperations() {
    if (!_formKey.currentState!.validate()) {
      return false;
    }

    final repository = ref.read(purchaseOrderRepositoryProvider);

    final order = widget.details.order;

    final operations = <Future<void> Function()>[];

    if (!_hasReceiving) {
      final supplier = _supplier.text.trim();
      final cost = double.parse(_cost.text.trim());
      final remarks = _remarks.text.trim();

      final generalChanged =
          supplier != order.supplierName ||
          cost != order.totalPurchaseCost ||
          remarks != (order.remarks ?? '').trim();

      if (generalChanged) {
        final request = EditPurchaseOrder(
          requestId: _requestId(),
          purchaseOrderId: order.id,
          supplierName: supplier,
          orderDate: order.orderDate,
          totalPurchaseCost: cost,
          remarks: remarks.isEmpty ? null : remarks,
          reason: 'Purchase order updated via Edit PO',
        );

        operations.add(() => repository.editPurchaseOrder(request));
      }

      if (_orderedItemsChanged()) {
        final brandState = ref.read(activeBrandsProvider);
        final activeNames = brands.toSet();

        final ready = brandState.asData != null &&
            !brandState.isLoading &&
            !brandState.hasError;

        final invalid = _items.any((item) {
          final retained = widget.details.items.any((old) {
            return item.id != null &&
                old.id == item.id &&
                old.brand == item.brand &&
                old.matCode == item.matCode.text.trim().toUpperCase();
          });

          return !retained &&
              (!ready || !activeNames.contains(item.brand));
        });

        if (invalid) {
          _showMessage(
            'Select an active brand when adding or changing a product.',
            error: true,
          );
          return false;
        }
        final request = EditPurchaseOrderItems(
          requestId: _requestId(),
          purchaseOrderId: order.id,
          reason: 'Ordered items updated via Edit PO',
          items: _items.map((item) {
            return CreatePurchaseOrderItem(
              brand: item.brand,
              matCode: item.matCode.text.trim().toUpperCase(),
              description: item.description.text.trim(),
              qtyOrdered: int.parse(item.ordered.text.trim()),
            );
          }).toList(),
        );

        operations.add(() => repository.editPurchaseOrderItems(request));
      }
    } else {
      for (final item in _items) {
        final corrected = int.parse(item.received.text.trim());

        if (corrected == item.originalReceived) {
          continue;
        }

        final decrease = item.originalReceived - corrected;

        if (decrease > 0 && item.selectedBales.length != decrease) {
          _showMessage(
            'Select the required bales for '
            '${item.matCode.text}.',
            error: true,
          );

          return false;
        }

        final request = CorrectReceiving(
          requestId: _requestId(),
          purchaseOrderItemId: item.id!,
          expectedQty: item.originalReceived,
          correctedQty: corrected,
          voidBaleIds: decrease > 0 ? item.selectedBales.toList() : const [],
          reason: 'Received QTY corrected via Edit PO',
        );

        operations.add(() => repository.correctReceiving(request));
      }
    }

    if (operations.isEmpty) {
      _showMessage('No changes to save.');
      return false;
    }

    _pendingOperations.addAll(operations);

    return true;
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    if (_pendingOperations.isEmpty &&
        !_refreshRequired &&
        !_prepareOperations()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      while (_pendingOperations.isNotEmpty) {
        await _pendingOperations.first();

        _pendingOperations.removeAt(0);
        _completedOperations++;
      }

      _refreshRequired = true;

      final repository = ref.read(purchaseOrderRepositoryProvider);

      await repository.getPurchaseOrderDetails(
        purchaseOrderId: widget.details.order.id,
        isOwner: true,
      );

      if (!mounted) return;

      ref.invalidate(purchaseOrdersProvider(true));

      ref.invalidate(
        purchaseOrderDetailsProvider((
          purchaseOrderId: widget.details.order.id,
          isOwner: true,
        )),
      );

      setState(() {
        _isSaving = false;
        _refreshRequired = false;
      });

      _showMessage('Purchase order successfully updated.');

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ref.invalidate(purchaseOrdersProvider(true));

      ref.invalidate(
        purchaseOrderDetailsProvider((
          purchaseOrderId: widget.details.order.id,
          isOwner: true,
        )),
      );

      _showMessage(
        _refreshRequired
            ? 'Changes saved. Unable to refresh. Retry refresh.'
            : 'Save incomplete. '
                  '$_completedOperations operation(s) confirmed. '
                  'Retry remaining changes.',
        error: true,
      );
    }
  }

  Widget _buildBaleSelection(_EditItem item) {
    final corrected = int.tryParse(item.received.text);

    if (corrected == null || corrected < 0) {
      return const SizedBox.shrink();
    }

    final difference = corrected - item.originalReceived;

    if (difference == 0) {
      return const SizedBox.shrink();
    }

    if (difference > 0) {
      return Padding(
        key: ObjectKey(item),
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          '${item.matCode.text}: '
          '+$difference new bale(s) upon saving.',
          style: const TextStyle(color: primaryBlue),
        ),
      );
    }

    final requiredCount = -difference;

    final eligibleBales = ref.watch(eligibleBalesProvider(item.id!));

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.matCode.text} — '
              'Select $requiredCount bale(s) to void',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            eligibleBales.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, stack) => TextButton(
                onPressed: _locked
                    ? null
                    : () => ref.invalidate(eligibleBalesProvider(item.id!)),
                child: const Text('Unable to load bales. Retry'),
              ),
              data: (bales) {
                if (bales.length < requiredCount) {
                  return const Text(
                    'Not enough eligible bales for this correction.',
                    style: TextStyle(color: Color(0xFFDC2626)),
                  );
                }

                return SizedBox(
                  height: 180,
                  child: ListView.builder(
                    itemCount: bales.length,
                    itemBuilder: (context, index) {
                      final bale = bales[index];

                      final selected = item.selectedBales.contains(bale.id);

                      return CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(bale.baleCode),
                        subtitle: Text(bale.status),
                        value: selected,
                        onChanged:
                            _locked ||
                                (!selected &&
                                    item.selectedBales.length >= requiredCount)
                            ? null
                            : (value) {
                                setState(() {
                                  if (value == true) {
                                    item.selectedBales.add(bale.id);
                                  } else {
                                    item.selectedBales.remove(bale.id);
                                  }
                                });
                              },
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              '${item.selectedBales.length}/'
              '$requiredCount selected',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemRow(_EditItem item) {
    final canEditOrdered = !_hasReceiving && !_locked;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 165,
            child: DropdownButtonFormField<String>(
              initialValue: item.brand,
              isExpanded: true,
              style: TextStyle(
                color: canEditOrdered
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF64748B),
              ),
              decoration: _decoration('', locked: !canEditOrdered),
              items: [
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('Select Brand'),
                ),
                ..._brandOptions(item.brand),
              ],
              validator: _requiredField,
              onChanged: canEditOrdered
                  ? (value) {
                      if (value != null) {
                        setState(() => item.brand = value);
                      }
                    }
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 120,
            child: TextFormField(
              controller: item.matCode,
              style: TextStyle(
                color: !canEditOrdered
                    ? const Color(0xFF64748B)
                    : const Color(0xFF1E293B),
              ),
              readOnly: !canEditOrdered,
              decoration: _decoration('', locked: !canEditOrdered),
              validator: _requiredField,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: item.description,
              style: TextStyle(
                color: !canEditOrdered
                    ? const Color(0xFF64748B)
                    : const Color(0xFF1E293B),
              ),
              readOnly: !canEditOrdered,
              decoration: _decoration('', locked: !canEditOrdered),
              validator: _requiredField,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: TextFormField(
              controller: item.ordered,
              style: TextStyle(
                color: !canEditOrdered
                    ? const Color(0xFF64748B)
                    : const Color(0xFF1E293B),
              ),
              readOnly: !canEditOrdered,
              keyboardType: TextInputType.number,
              decoration: _decoration('', locked: !canEditOrdered),
              validator: _validateOrdered,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: TextFormField(
              controller: item.received,
              style: TextStyle(
                color: (!_hasReceiving || _locked)
                    ? const Color(0xFF64748B)
                    : const Color(0xFF1E293B),
              ),
              readOnly: !_hasReceiving || _locked,
              keyboardType: TextInputType.number,
              decoration: _decoration('', locked: !_hasReceiving || _locked),
              validator: (value) => _validateReceived(value, item),
              onChanged: (_) {
                setState(() {
                  item.selectedBales.clear();
                });
              },
            ),
          ),
          if (!_hasReceiving)
            SizedBox(
              width: 40,
              child: IconButton(
                tooltip: 'Remove Item',
                onPressed: _locked || _items.length <= 1
                    ? null
                    : () => _removeItem(item),
                icon: const Icon(Icons.remove_circle_outline),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemsTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Purchase Order Items',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            if (!_hasReceiving)
              OutlinedButton.icon(
                onPressed: _locked ? null : _addItem,
                icon: const Icon(Icons.add),
                label: const Text('Add Item'),
              ),
          ],
        ),

        // RECEIVING HISTORY INDICATOR
        if (_hasReceiving) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, color: Color(0xFF64748B)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Receiving history exists. '
                    'Only Received QTY can be edited.',
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        LayoutBuilder(
          builder: (context, constraints) {
            final width = max(constraints.maxWidth, 760.0);

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      color: const Color(0xFFF1F5F9),
                      child: Row(
                        children: [
                          const SizedBox(width: 165, child: Text('Brand')),
                          const SizedBox(width: 8),
                          const SizedBox(width: 120, child: Text('Mat Code')),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Description')),
                          const SizedBox(width: 8),
                          const SizedBox(width: 90, child: Text('Ordered')),
                          const SizedBox(width: 8),
                          const SizedBox(width: 90, child: Text('Received')),
                          if (!_hasReceiving) const SizedBox(width: 40),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._items.map(_buildItemRow),
                    const Divider(),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'TOTAL QTY',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: Text(
                            '$_totalOrdered',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 90,
                          child: Text(
                            '$_totalReceived',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),
                        ),
                        if (!_hasReceiving) const SizedBox(width: 40),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (_hasReceiving) ..._items.map(_buildBaleSelection),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final brandState = ref.watch(activeBrandsProvider);
    final order = widget.details.order;

    final generalReadOnly = _hasReceiving || _locked;

    return PopScope(
      canPop: !_locked,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        title: const Row(
          children: [
            Icon(Icons.edit_outlined, color: primaryBlue),
            SizedBox(width: 12),
            Expanded(child: Text('Edit Purchase Order')),
          ],
        ),
        content: SizedBox(
          width: 950,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(4),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InputDecorator(
                          decoration: _decoration('PO Number', locked: true),
                          child: Text(
                            order.poNumber,
                            style: const TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: InputDecorator(
                          decoration: _decoration('Order Date', locked: true),
                          child: Text(
                            _formatDate(order.orderDate),
                            style: const TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _supplier,
                    style: TextStyle(
                      color: generalReadOnly
                          ? const Color(0xFF64748B)
                          : const Color(0xFF1E293B),
                    ),
                    readOnly: generalReadOnly,
                    decoration: _decoration(
                      'Supplier Name',
                      locked: generalReadOnly,
                    ),
                    validator: _requiredField,
                  ),

                  const SizedBox(height: 24),

                  if (!_hasReceiving && brandState.isLoading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (!_hasReceiving && brandState.hasError)
                    TextButton.icon(
                      onPressed: () => ref.invalidate(activeBrandsProvider),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Unable to load brands. Retry'),
                    ),
                  if (!_hasReceiving &&
                      brandState.asData?.value.isEmpty == true)
                    const Text('No active brands available for new items.'),
                  _buildItemsTable(),

                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _cost,
                    style: TextStyle(
                      color: generalReadOnly
                          ? const Color(0xFF64748B)
                          : const Color(0xFF1E293B),
                    ),
                    readOnly: generalReadOnly,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _decoration(
                      'Total Purchase Cost (PHP)',
                      locked: generalReadOnly,
                    ),
                    validator: _validateCost,
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _remarks,
                    style: TextStyle(
                      color: generalReadOnly
                          ? const Color(0xFF64748B)
                          : const Color(0xFF1E293B),
                    ),
                    readOnly: generalReadOnly,
                    decoration: _decoration(
                      'Remarks (Optional)',
                      locked: generalReadOnly,
                    ),
                    maxLines: 2,
                  ),

                  if (_pendingOperations.isNotEmpty || _refreshRequired)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        _refreshRequired
                            ? 'Changes saved. Refresh required.'
                            : '$_completedOperations operation(s) '
                                  'confirmed. Pending operations '
                                  'will reuse their request IDs.',
                        style: const TextStyle(color: primaryBlue),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _locked ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveChanges,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _isSaving
                  ? 'Saving...'
                  : _refreshRequired
                  ? 'Retry Refresh'
                  : _pendingOperations.isNotEmpty
                  ? 'Retry Save'
                  : 'Save Changes',
            ),
          ),
        ],
      ),
    );
  }
}
