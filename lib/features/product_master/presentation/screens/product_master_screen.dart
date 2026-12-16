import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product_bale.dart';
import '../providers/product_master_provider.dart';
import '../dialogs/set_selling_price_dialog.dart';

class ProductMasterScreen extends ConsumerStatefulWidget {
  final bool isOwner;
  final bool canView;

  const ProductMasterScreen({
    super.key,
    required this.isOwner,
    this.canView = false,
  });

  @override
  ConsumerState<ProductMasterScreen> createState() =>
      _ProductMasterScreenState();
}

class _ProductMasterScreenState extends ConsumerState<ProductMasterScreen> {
  static const _blue = Color(0xFF2563EB);
  static const _green = Color(0xFF16A34A);
  static const _orange = Color(0xFFD97706);

  final _searchController = TextEditingController();

  String _search = '';
  String _brand = '';
  String _status = '';
  String _poNumber = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatPrice(double? value) {
    if (value == null) return '—';

    final parts = value.toStringAsFixed(2).split('.');

    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return '₱$whole.${parts[1]}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'AVAILABLE':
        return _green;
      case 'UNPRICED':
        return _orange;
      case 'UNPAID':
        return _orange;
      case 'FOR RELEASE':
        return _blue;
      case 'RELEASED':
        return const Color(0xFF64748B);
      default:
        return const Color(0xFF64748B);
    }
  }

  List<String> _uniqueValues(Iterable<String> values) {
    return values.toSet().toList()..sort();
  }

  List<ProductBale> _filterBales(List<ProductBale> bales) {
    final keyword = _search.trim().toLowerCase();

    return bales.where((bale) {
      final matchesSearch =
          keyword.isEmpty ||
          bale.matCode.toLowerCase().contains(keyword) ||
          bale.baleCode.toLowerCase().contains(keyword) ||
          bale.description.toLowerCase().contains(keyword);

      final matchesBrand = _brand.isEmpty || bale.brand == _brand;

      final matchesStatus = _status.isEmpty || bale.status == _status;

      final matchesPO = _poNumber.isEmpty || bale.poNumber == _poNumber;

      return matchesSearch && matchesBrand && matchesStatus && matchesPO;
    }).toList();
  }

  Future<void> _openPricingDialog() async {
    if (!widget.isOwner) return;

    final productState = ref.read(productBalesProvider(true));

    if (productState.isLoading || productState.hasError) {
      return;
    }

    final bales = productState.asData?.value;

    if (bales == null || bales.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No received bales available for pricing.'),
        ),
      );

      return;
    }

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => SetSellingPriceDialog(bales: bales),
    );

    if (!mounted) return;

    _clearFilters();

    ref.invalidate(productBalesProvider(true));
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _search = '';
      _brand = '';
      _status = '';
      _poNumber = '';
    });
  }

  Widget _summaryCard({
    required String label,
    required int value,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$value',
                    style: TextStyle(
                      color: color,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String> onChanged,
  }) {
    final selectedValue = options.contains(value) ? value : '';

    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$selectedValue'),
      initialValue: selectedValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
      items: [
        const DropdownMenuItem(value: '', child: Text('All')),
        ...options.map(
          (option) => DropdownMenuItem(
            value: option,
            child: Text(option, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: (value) => onChanged(value ?? ''),
    );
  }

  Widget _statusLabel(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTable(List<ProductBale> bales) {
    if (bales.isEmpty) {
      return const Center(child: Text('No product records found.'));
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
                columnSpacing: 24,
                horizontalMargin: 16,
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('PO Number')),
                  DataColumn(label: Text('Brand')),
                  DataColumn(label: Text('Mat Code')),
                  DataColumn(label: Text('Bale Code')),
                  DataColumn(label: Text('Description')),
                  DataColumn(label: Text('Selling Price'), numeric: true),
                  DataColumn(label: Text('Status')),
                ],
                rows: List.generate(bales.length, (index) {
                  final bale = bales[index];

                  return DataRow(
                    cells: [
                      DataCell(Text('${index + 1}')),
                      DataCell(Text(bale.poNumber)),
                      DataCell(Text(bale.brand)),
                      DataCell(Text(bale.matCode)),
                      DataCell(Text(bale.baleCode)),
                      DataCell(Text(bale.description)),
                      DataCell(
                        Text(
                          _formatPrice(bale.sellingPrice),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(_statusLabel(bale.status)),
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

  Widget _buildContent(List<ProductBale> bales) {
    final totalPriced = bales.where((bale) => bale.isPriced).length;

    final totalUnpriced = bales.length - totalPriced;

    final brands = _uniqueValues(bales.map((bale) => bale.brand));

    final statuses = _uniqueValues(bales.map((bale) => bale.status));

    final poNumbers = _uniqueValues(bales.map((bale) => bale.poNumber));

    final filteredBales = _filterBales(bales);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.isOwner) ...[
          Row(
            children: [
              _summaryCard(
                label: 'Total Bales',
                value: bales.length,
                color: _blue,
                icon: Icons.inventory_2_outlined,
              ),
              const SizedBox(width: 16),
              _summaryCard(
                label: 'Priced',
                value: totalPriced,
                color: _green,
                icon: Icons.sell_outlined,
              ),
              const SizedBox(width: 16),
              _summaryCard(
                label: 'Unpriced',
                value: totalUnpriced,
                color: _orange,
                icon: Icons.pending_actions_outlined,
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search product...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (value) {
                          setState(() => _search = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _filterDropdown(
                        label: 'Brand',
                        value: _brand,
                        options: brands,
                        onChanged: (value) {
                          setState(() => _brand = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _filterDropdown(
                        label: 'Status',
                        value: _status,
                        options: statuses,
                        onChanged: (value) {
                          setState(() => _status = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _filterDropdown(
                        label: 'PO Number',
                        value: _poNumber,
                        options: poNumbers,
                        onChanged: (value) {
                          setState(() => _poNumber = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Clear filters',
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.filter_alt_off),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Expanded(child: _buildTable(filteredBales)),
                const Divider(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Showing ${filteredBales.length} '
                    'of ${bales.length} records',
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOwner && !widget.canView) {
      return const Center(child: Text('Access denied.'));
    }

    final productState = ref.watch(productBalesProvider(widget.isOwner));

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Product Master List',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Product information and selling prices',
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  _clearFilters();

                  ref.invalidate(productBalesProvider(widget.isOwner));
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
              if (widget.isOwner) ...[
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: productState.isLoading || productState.hasError
                      ? null
                      : _openPricingDialog,
                  icon: const Icon(Icons.sell_outlined),
                  label: const Text('Set Selling Price'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: productState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    const Text('Unable to load Product Master List.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref.invalidate(productBalesProvider(widget.isOwner));
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: _buildContent,
            ),
          ),
        ],
      ),
    );
  }
}
