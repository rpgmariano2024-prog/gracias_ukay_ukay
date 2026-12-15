
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/purchase_order_details.dart';
import '../../domain/entities/receive_purchase_order_item.dart';
import '../providers/purchase_order_provider.dart';

class ReceivePurchaseOrderDialog extends ConsumerStatefulWidget {
  final PurchaseOrderDetails details;
  final bool isOwner;

  const ReceivePurchaseOrderDialog({
    super.key,
    required this.details,
    required this.isOwner,
  });

  @override
  ConsumerState<ReceivePurchaseOrderDialog> createState() =>
      _ReceivePurchaseOrderDialogState();
}

class _ReceivePurchaseOrderDialogState
    extends ConsumerState<ReceivePurchaseOrderDialog> {
  final _formKey = GlobalKey<FormState>();

  final Map<String, TextEditingController> _controllers = {};
  final List<ReceivePurchaseOrderItem> _pendingItems = [];

  bool _isSaving = false;
  bool _refreshRequired = false;

  int _completedItems = 0;

  String? _errorMessage;

  static const Color _primaryBlue = Color(0xFF2563EB);
  static const Color _secondaryText = Color(0xFF64748B);
  static const Color _successGreen = Color(0xFF16A34A);

  bool get _locked =>
      _isSaving || _pendingItems.isNotEmpty || _refreshRequired;

  @override
  void initState() {
    super.initState();

    for (final item in widget.details.items) {
      _controllers[item.id] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  int _receiveQty(String itemId) {
    final value = int.tryParse(
      _controllers[itemId]?.text.trim() ?? '',
    );

    if (value == null || value < 0 || value > 10000) {
      return 0;
    }

    return value;
  }

  int get _totalReceiving {
    return widget.details.items.fold<int>(
      0,
      (total, item) => total + _receiveQty(item.id),
    );
  }

  String? _validateQty(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final qty = int.tryParse(text);

    if (qty == null || qty < 0) {
      return 'Invalid QTY';
    }

    if (qty > 10000) {
      return 'Max 10000';
    }

    return null;
  }

  String _generateRequestId() {
    final random = Random.secure();

    final bytes = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    );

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

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  void _prepareReceiving() {
    _pendingItems.clear();
    _completedItems = 0;

    for (final item in widget.details.items) {
      final qty = _receiveQty(item.id);

      if (qty > 0) {
        _pendingItems.add(
          ReceivePurchaseOrderItem(
            requestId: _generateRequestId(),
            purchaseOrderItemId: item.id,
            qtyReceived: qty,
          ),
        );
      }
    }
  }

  Future<void> _saveReceiving() async {
    if (_isSaving) {
      return;
    }

    if (_pendingItems.isEmpty && !_refreshRequired) {
      if (!_formKey.currentState!.validate()) {
        return;
      }

      if (_totalReceiving <= 0) {
        setState(() {
          _errorMessage = 'Enter at least one Receive Now quantity.';
        });

        return;
      }

      _prepareReceiving();
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final repository = ref.read(
      purchaseOrderRepositoryProvider,
    );

    final args = (
      purchaseOrderId: widget.details.order.id,
      isOwner: widget.isOwner,
    );

    try {
      while (_pendingItems.isNotEmpty) {
        final item = _pendingItems.first;

        await repository.receivePurchaseOrderItem(item);

        _pendingItems.removeAt(0);
        _completedItems++;

        if (!mounted) {
          return;
        }

        setState(() {});
      }

      _refreshRequired = true;

      await repository.getPurchaseOrderDetails(
        purchaseOrderId: args.purchaseOrderId,
        isOwner: args.isOwner,
      );

      if (!mounted) {
        return;
      }

      ref.invalidate(
        purchaseOrdersProvider(widget.isOwner),
      );

      ref.invalidate(
        purchaseOrderDetailsProvider(args),
      );

      setState(() {
        _isSaving = false;
        _refreshRequired = false;
      });

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ref.invalidate(
        purchaseOrdersProvider(widget.isOwner),
      );

      ref.invalidate(
        purchaseOrderDetailsProvider(args),
      );

      setState(() {
        _isSaving = false;

        if (_refreshRequired) {
          _errorMessage =
              'Receiving saved. Unable to refresh data. '
              'Click Retry Refresh.';
        } else {
          _errorMessage =
              'Unable to confirm all receiving requests. '
              'Confirmed item lines: $_completedItems. '
              'Pending item lines: ${_pendingItems.length}. '
              'Click Retry Receiving.';
        }
      });
    }
  }

  Widget _buildInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: _secondaryText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildTotalOrdered() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Text(
            'Total Ordered',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            widget.details.order.totalOrdered?.toString() ?? '—',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityText(
    String value, {
    Color? color,
    bool bold = false,
  }) {
    return Center(
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          fontSize: bold ? 16 : 14,
        ),
      ),
    );
  }

  Widget _buildItemsTable() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
            ),
            child: DataTable(
              horizontalMargin: 16,
              columnSpacing: 24,
              headingRowHeight: 48,
              dataRowMinHeight: 76,
              dataRowMaxHeight: 88,
              headingRowColor: const WidgetStatePropertyAll(
                Color(0xFFF1F5F9),
              ),
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
              columns: [
                const DataColumn(
                  label: Text('Brand'),
                ),
                const DataColumn(
                  label: Text('Mat Code'),
                ),
                const DataColumn(
                  label: Text('Description'),
                ),
                if (widget.isOwner)
                  const DataColumn(
                    label: Expanded(
                      child: Text(
                        'Ordered',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                const DataColumn(
                  label: Expanded(
                    child: Text(
                      'Received',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const DataColumn(
                  label: Expanded(
                    child: Text(
                      'Receive Now',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
              rows: [
                ...widget.details.items.map(
                  (item) => DataRow(
                    cells: [
                      DataCell(Text(item.brand)),
                      DataCell(Text(item.matCode)),
                      DataCell(Text(item.description)),
                      if (widget.isOwner)
                        DataCell(
                          _buildQuantityText(
                            item.qtyOrdered?.toString() ?? '—',
                          ),
                        ),
                      DataCell(
                        _buildQuantityText(
                          item.qtyReceived.toString(),
                        ),
                      ),
                      DataCell(
                        Center(
                          child: SizedBox(
                            width: 115,
                            child: TextFormField(
                              controller: _controllers[item.id],
                              readOnly: _locked,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              validator: _validateQty,
                              decoration: const InputDecoration(
                                hintText: '0',
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                              ),
                              onChanged: (_) {
                                setState(() {
                                  _errorMessage = null;
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // TOTAL ROW
                DataRow(
                  color: const WidgetStatePropertyAll(
                    Color(0xFFF1F5F9),
                  ),
                  cells: [
                    const DataCell(
                      Text(
                        'TOTAL',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const DataCell(SizedBox.shrink()),
                    const DataCell(SizedBox.shrink()),
                    if (widget.isOwner)
                      DataCell(
                        _buildQuantityText(
                          widget.details.order.totalOrdered
                                  ?.toString() ??
                              '—',
                          bold: true,
                        ),
                      ),
                    DataCell(
                      _buildQuantityText(
                        widget.details.order.totalReceived.toString(),
                        color: _successGreen,
                        bold: true,
                      ),
                    ),
                    DataCell(
                      _buildQuantityText(
                        _totalReceiving.toString(),
                        color: _primaryBlue,
                        bold: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFFECACA),
        ),
      ),
      child: Text(
        _errorMessage ?? '',
        style: const TextStyle(
          color: Color(0xFFDC2626),
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.details.order;

    return PopScope(
      canPop: !_locked,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        title: const Row(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              color: _primaryBlue,
              size: 28,
            ),
            SizedBox(width: 12),
            Text('Receive Items'),
          ],
        ),
        content: SizedBox(
          width: 950,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildInfo(
                          'PO Number',
                          order.poNumber,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildInfo(
                          'Order Date',
                          _formatDate(order.orderDate),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: _buildInfo(
                          'Supplier',
                          order.supplierName,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  if (widget.isOwner) ...[
                    _buildTotalOrdered(),
                    const SizedBox(height: 20),
                  ],

                  _buildItemsTable(),

                  if (_isSaving) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                  ],

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    _buildErrorMessage(),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _locked
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveReceiving,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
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
                      : _pendingItems.isNotEmpty
                          ? 'Retry Receiving'
                          : 'Save Receiving',
            ),
          ),
        ],
      ),
    );
  }
}
