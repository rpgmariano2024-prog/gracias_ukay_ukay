import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product_bale.dart';
import '../../domain/entities/product_pricing_details.dart';
import '../../domain/entities/set_selling_price.dart';
import '../providers/product_master_provider.dart';

class SetSellingPriceDialog extends ConsumerStatefulWidget {
  final List<ProductBale> bales;

  const SetSellingPriceDialog({super.key, required this.bales});

  @override
  ConsumerState<SetSellingPriceDialog> createState() =>
      _SetSellingPriceDialogState();
}

class _SetSellingPriceDialogState extends ConsumerState<SetSellingPriceDialog> {
  static const _blue = Color(0xFF2563EB);
  static const _green = Color(0xFF16A34A);
  static const _orange = Color(0xFFD97706);

  final _controllers = <String, TextEditingController>{};
  final _savedPrices = <String, double?>{};

  ProductPricingDetails? _details;

  String? _selectedPO;
  String? _errorMessage;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasSaved = false;
  bool _needsReload = false;

  Map<String, String> get _purchaseOrders {
    final orders = <String, String>{};

    for (final bale in widget.bales) {
      if (bale.status != 'VOIDED') {
        orders[bale.purchaseOrderId] = bale.poNumber;
      }
    }

    return orders;
  }

  bool get _hasChanges {
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      final saved = _savedPrices[entry.key];

      if (text.isEmpty) {
        if (saved != null) return true;
        continue;
      }

      final entered = double.tryParse(text);

      if (entered == null || entered != saved) {
        return true;
      }
    }

    return false;
  }

  String _formatMoney(double value) {
    final parts = value.toStringAsFixed(2).split('.');

    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return '₱$whole.${parts[1]}';
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    _controllers.clear();
    _savedPrices.clear();
  }

  Future<bool> _confirmDiscard() async {
    if (!_hasChanges) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unsaved Changes'),
        content: const Text('Discard unsaved selling prices?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    return result == true;
  }

  Future<void> _selectPO(String? purchaseOrderId) async {
    if (purchaseOrderId == null || _isSaving || _isLoading) {
      return;
    }

    if (!await _confirmDiscard()) return;
    if (!mounted) return;

    await _loadDetails(purchaseOrderId);
  }

  Future<void> _loadDetails(String purchaseOrderId) async {
    setState(() {
      _selectedPO = purchaseOrderId;
      _isLoading = true;
      _errorMessage = null;
      _details = null;
    });

    _disposeControllers();

    try {
      ref.invalidate(productPricingDetailsProvider(purchaseOrderId));

      final details = await ref.read(
        productPricingDetailsProvider(purchaseOrderId).future,
      );

      if (!mounted) return;

      for (final bale in details.activeBales) {
        _savedPrices[bale.id] = bale.sellingPrice;

        if (bale.canEditPrice) {
          _controllers[bale.id] = TextEditingController(
            text: bale.sellingPrice?.toStringAsFixed(2) ?? '',
          );
        }
      }

      setState(() {
        _details = details;
        _needsReload = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load purchase order pricing details.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  double get _totalSellingValue {
    final details = _details;

    if (details == null) return 0;

    return details.activeBales.fold<double>(0, (total, bale) {
      final controller = _controllers[bale.id];

      if (controller == null) {
        return total + (_savedPrices[bale.id] ?? 0);
      }

      final entered = double.tryParse(controller.text.trim());

      if (entered == null || !entered.isFinite || entered <= 0) {
        return total;
      }

      return total + entered;
    });
  }

  int get _totalPriced {
    return _savedPrices.values.where((price) => price != null).length;
  }

  void _clearChanges() {
    setState(() {
      for (final entry in _controllers.entries) {
        entry.value.text = _savedPrices[entry.key]?.toStringAsFixed(2) ?? '';
      }

      _errorMessage = null;
    });
  }

  List<SetSellingPrice> _validatePrices() {
    final changes = <SetSellingPrice>[];

    for (final bale in _details!.activeBales) {
      final controller = _controllers[bale.id];

      if (controller == null) continue;

      final text = controller.text.trim();
      final saved = _savedPrices[bale.id];

      if (text.isEmpty) {
        if (saved != null) {
          throw FormatException(
            '${bale.baleCode}: Existing price cannot be blank.',
          );
        }

        continue;
      }

      final price = double.tryParse(text);

      final validFormat = RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text);

      if (!validFormat ||
          price == null ||
          !price.isFinite ||
          price <= 0 ||
          price > 999999999999.99) {
        throw FormatException('${bale.baleCode}: Enter a valid selling price.');
      }

      if (price != saved) {
        changes.add(SetSellingPrice(baleId: bale.id, sellingPrice: price));
      }
    }

    return changes;
  }

  Future<void> _savePrices() async {
    if (_details == null || _isSaving || _needsReload) {
      return;
    }

    late final List<SetSellingPrice> changes;

    try {
      changes = _validatePrices();
    } on FormatException catch (error) {
      setState(() {
        _errorMessage = error.message;
      });

      return;
    }

    if (changes.isEmpty) {
      setState(() {
        _errorMessage = 'No selling price changes to save.';
      });

      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final repository = ref.read(productMasterRepositoryProvider);

    var savedCount = 0;

    try {
      for (final pricing in changes) {
        await repository.setSellingPrice(pricing);

        if (!mounted) return;

        _savedPrices[pricing.baleId] = pricing.sellingPrice;

        _controllers[pricing.baleId]?.text = pricing.sellingPrice
            .toStringAsFixed(2);

        savedCount++;
        _hasSaved = true;
      }

      ref.invalidate(productBalesProvider(true));

      if (!mounted) return;

      await _loadDetails(_selectedPO!);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$savedCount selling price(s) saved successfully.'),
          backgroundColor: _green,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ref.invalidate(productBalesProvider(true));

      setState(() {
        _needsReload = true;

        _errorMessage =
            '$savedCount of ${changes.length} updates '
            'confirmed. Another update may have failed '
            'or its response was interrupted. '
            'Reload pricing details before saving again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _reloadAfterError() async {
    final purchaseOrderId = _selectedPO;

    if (purchaseOrderId == null || _isLoading || _isSaving) {
      return;
    }

    final drafts = <String, String>{};

    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      final saved = _savedPrices[entry.key];

      if (text.isNotEmpty && double.tryParse(text) != saved) {
        drafts[entry.key] = text;
      }
    }

    await _loadDetails(purchaseOrderId);

    if (!mounted || _details == null) return;

    setState(() {
      for (final entry in drafts.entries) {
        final controller = _controllers[entry.key];

        if (controller != null) {
          controller.text = entry.value;
        }
      }
    });

    ref.invalidate(productBalesProvider(true));
  }

  Future<void> _closeDialog() async {
    if (_isSaving || _isLoading) return;

    if (!await _confirmDiscard()) return;
    if (!mounted) return;

    ref.invalidate(productBalesProvider(true));

    Navigator.of(context).pop(_hasSaved);
  }

  Widget _info({required String label, required String value, Color? color}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
            const SizedBox(height: 3),
            Tooltip(
              message: value,
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color ?? const Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _counter({
    required String label,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.20)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceField(ProductBale bale) {
    final controller = _controllers[bale.id];

    if (controller == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 14, color: Color(0xFF64748B)),
          const SizedBox(width: 4),
          Text(
            _formatMoney(_savedPrices[bale.id] ?? 0),
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      );
    }

    return SizedBox(
      width: 130,
      height: 34,
      child: TextField(
        controller: controller,
        enabled: !_isSaving && !_needsReload,
        textAlign: TextAlign.right,
        style: const TextStyle(fontSize: 13),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          LengthLimitingTextInputFormatter(15),
        ],
        decoration: InputDecoration(
          prefixText: '₱ ',
          hintText: '0.00',
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 6,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildTable(ProductPricingDetails details) {
    final bales = details.activeBales;

    if (bales.isEmpty) {
      return const Center(child: Text('No received bales found.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF1F5F9),
                ),
                columnSpacing: 12,
                horizontalMargin: 8,
                headingRowHeight: 34,
                dataRowMinHeight: 40,
                dataRowMaxHeight: 44,
                headingTextStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                dataTextStyle: const TextStyle(fontSize: 12),
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('Brand')),
                  DataColumn(label: Text('Mat Code')),
                  DataColumn(label: Text('Bale Code')),
                  DataColumn(label: Text('Description')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Selling Price')),
                ],
                rows: List.generate(bales.length, (index) {
                  final bale = bales[index];

                  final status =
                      bale.status == 'UNPRICED' && _savedPrices[bale.id] != null
                      ? 'AVAILABLE'
                      : bale.status;

                  return DataRow(
                    cells: [
                      DataCell(Text('${index + 1}')),
                      DataCell(Text(bale.brand)),
                      DataCell(Text(bale.matCode)),
                      DataCell(Text(bale.baleCode)),
                      DataCell(
                        SizedBox(
                          width: 180,
                          child: Text(
                            bale.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          status,
                          style: TextStyle(
                            color: status == 'UNPRICED'
                                ? _orange
                                : status == 'AVAILABLE'
                                ? _green
                                : const Color(0xFF64748B),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(_buildPriceField(bale)),
                    ],
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetails(ProductPricingDetails details) {
    final totalReceived = details.totalReceived;

    final date =
        '${details.orderDate.month.toString().padLeft(2, '0')}/'
        '${details.orderDate.day.toString().padLeft(2, '0')}/'
        '${details.orderDate.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _info(label: 'Supplier', value: details.supplierName),
            _info(label: 'Order Date', value: date),
            _info(
              label: 'Total Purchase Cost',
              value: _formatMoney(details.totalPurchaseCost),
            ),
            _info(
              label: 'Total Selling Value',
              value: _formatMoney(_totalSellingValue),
              color: _blue,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _counter(
              label: 'Total Received',
              value: totalReceived,
              color: _blue,
            ),
            const SizedBox(width: 8),
            _counter(label: 'Priced', value: _totalPriced, color: _green),
            const SizedBox(width: 8),
            _counter(
              label: 'Unpriced',
              value: totalReceived - _totalPriced,
              color: _orange,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(child: _buildTable(details)),
        const Divider(height: 12),
        Row(
          children: [
            const Text(
              'TOTAL SELLING VALUE',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Text(
              _formatMoney(_totalSellingValue),
              style: const TextStyle(
                color: _blue,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = _purchaseOrders.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: SizedBox(
          width: 1180,
          height: 740,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sell_outlined, color: _blue, size: 22),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Set Selling Price',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 260),
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(_selectedPO),
                            initialValue: _selectedPO,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF1E293B),
                            ),
                            decoration: InputDecoration(
                              labelText: 'Purchase Order',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            items: orders.map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry.key,
                                child: Text(entry.value),
                              );
                            }).toList(),
                            onChanged: _isLoading || _isSaving
                                ? null
                                : _selectPO,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _details != null
                      ? _buildDetails(_details!)
                      : Center(
                          child: Text(
                            orders.isEmpty
                                ? 'No received purchase orders.'
                                : 'Select a Purchase Order.',
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                const Divider(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed:
                          _details == null ||
                              _isLoading ||
                              _isSaving ||
                              _needsReload
                          ? null
                          : _clearChanges,
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: const Text('Clear'),
                    ),
                    if (_needsReload ||
                        (_details == null && _selectedPO != null)) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _isLoading || _isSaving
                            ? null
                            : _reloadAfterError,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Reload'),
                      ),
                    ],
                    const Spacer(),
                    OutlinedButton(
                      onPressed: _isSaving || _isLoading ? null : _closeDialog,
                      child: const Text('Close'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed:
                          _details == null ||
                              _isLoading ||
                              _isSaving ||
                              _needsReload ||
                              !_hasChanges
                          ? null
                          : _savePrices,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(_isSaving ? 'Saving...' : 'Save Prices'),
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
}
