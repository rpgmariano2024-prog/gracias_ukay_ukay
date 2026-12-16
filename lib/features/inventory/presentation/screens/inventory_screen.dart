import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/inventory_bale.dart';
import '../providers/inventory_provider.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  final bool isOwner;
  final bool canView;

  const InventoryScreen({
    super.key,
    required this.isOwner,
    this.canView = false,
  });

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  static const _blue = Color(0xFF2563EB);
  static const _green = Color(0xFF16A34A);
  static const _orange = Color(0xFFD97706);
  static const _gray = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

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

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'AVAILABLE':
        return _green;
      case 'UNPRICED':
      case 'UNPAID':
        return _orange;
      case 'FOR RELEASE':
        return _blue;
      default:
        return _gray;
    }
  }

  List<String> _uniqueValues(Iterable<String> values) {
    return values.toSet().toList()..sort();
  }

  List<InventoryBale> _filterBales(List<InventoryBale> bales) {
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

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _search = '';
      _brand = '';
      _status = '';
      _poNumber = '';
    });
  }

  void _refresh() {
    _clearFilters();
    ref.invalidate(inventoryBalesProvider);
  }

  Widget _summaryCard({
    required String label,
    required int value,
    required Color color,
  }) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 22,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _gray,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value.toString(),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(List<InventoryBale> bales) {
    final available = bales.where((b) => b.isAvailable).length;

    final forRelease = bales.where((b) => b.isForRelease).length;

    final cards = <Widget>[
      if (widget.isOwner) ...[
        _summaryCard(
          label: 'Total Received',
          value: bales.length,
          color: _blue,
        ),
        _summaryCard(
          label: 'Warehouse Stock',
          value: bales.where((b) => b.isWarehouseStock).length,
          color: _blue,
        ),
      ],
      _summaryCard(label: 'Available Stock', value: available, color: _green),
      if (widget.isOwner) ...[
        _summaryCard(
          label: 'Unpriced',
          value: bales.where((b) => b.isUnpriced).length,
          color: _orange,
        ),
        _summaryCard(
          label: 'Unpaid',
          value: bales.where((b) => b.isUnpaid).length,
          color: _orange,
        ),
      ],
      _summaryCard(label: 'For Release', value: forRelease, color: _blue),
      if (widget.isOwner)
        _summaryCard(
          label: 'Released',
          value: bales.where((b) => b.isReleased).length,
          color: _gray,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;

        final availableWidth = constraints.maxWidth;

        final cardWidth = widget.isOwner
            ? ((availableWidth - spacing * 6) / 7)
                  .clamp(100.0, double.infinity)
                  .toDouble()
            : 160.0;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: spacing),
                SizedBox(width: cardWidth, child: cards[i]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _filterDropdown({
    required String label,
    required String selectedValue,
    required List<String> values,
    required ValueChanged<String?> onChanged,
  }) {
    final validValue = values.contains(selectedValue) ? selectedValue : '';

    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$validValue'),
      initialValue: validValue,
      isExpanded: true,
      style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12),
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
      ),
      items: [
        const DropdownMenuItem(value: '', child: Text('All')),
        ...values.map(
          (value) => DropdownMenuItem(
            value: value,
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildFilters(
    List<String> brands,
    List<String> statuses,
    List<String> poNumbers,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth >= 900;

        final searchField = TextField(
          controller: _searchController,
          style: const TextStyle(fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'Search Mat Code, Bale Code, Description',
            hintStyle: TextStyle(fontSize: 12),
            prefixIcon: Icon(Icons.search, size: 18),
            border: OutlineInputBorder(),
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          onChanged: (value) {
            setState(() => _search = value);
          },
        );

        final brandFilter = _filterDropdown(
          label: 'Brand',
          selectedValue: _brand,
          values: brands,
          onChanged: (value) {
            setState(() => _brand = value ?? '');
          },
        );

        final statusFilter = _filterDropdown(
          label: 'Status',
          selectedValue: _status,
          values: statuses,
          onChanged: (value) {
            setState(() => _status = value ?? '');
          },
        );

        final poFilter = _filterDropdown(
          label: 'PO Number',
          selectedValue: _poNumber,
          values: poNumbers,
          onChanged: (value) {
            setState(() => _poNumber = value ?? '');
          },
        );

        final clearButton = TextButton.icon(
          onPressed: _clearFilters,
          icon: const Icon(Icons.filter_alt_off, size: 16),
          label: const Text('Clear Filters', style: TextStyle(fontSize: 12)),
        );

        if (compact) {
          return Row(
            children: [
              Expanded(flex: 3, child: searchField),
              const SizedBox(width: 8),
              Expanded(child: brandFilter),
              const SizedBox(width: 8),
              Expanded(child: statusFilter),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: poFilter),
              const SizedBox(width: 8),
              clearButton,
            ],
          );
        }

        return Column(
          children: [
            searchField,
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(width: 130, child: brandFilter),
                SizedBox(width: 130, child: statusFilter),
                SizedBox(width: 160, child: poFilter),
                clearButton,
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _statusLabel(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTable(List<InventoryBale> bales) {
    if (bales.isEmpty) {
      return const Center(child: Text('No inventory records found.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowHeight: 36,
                dataRowMinHeight: 34,
                dataRowMaxHeight: 34,
                horizontalMargin: 12,
                columnSpacing: 18,
                dividerThickness: 0.5,
                headingTextStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
                dataTextStyle: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF334155),
                ),
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF1F5F9),
                ),
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('PO Number')),
                  DataColumn(label: Text('Date Received')),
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
                    color: WidgetStateProperty.all(
                      index.isEven ? Colors.white : const Color(0xFFF8FAFC),
                    ),
                    cells: [
                      DataCell(Text('${index + 1}')),
                      DataCell(Text(bale.poNumber)),
                      DataCell(Text(_formatDate(bale.dateReceived))),
                      DataCell(Text(bale.brand)),
                      DataCell(Text(bale.matCode)),
                      DataCell(Text(bale.baleCode)),
                      DataCell(Text(bale.description)),
                      DataCell(Text(_formatPrice(bale.sellingPrice))),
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

  Widget _buildContent(List<InventoryBale> bales) {
    final brands = _uniqueValues(bales.map((b) => b.brand));

    final poNumbers = _uniqueValues(bales.map((b) => b.poNumber));

    final statuses = widget.isOwner
        ? ['AVAILABLE', 'UNPRICED', 'UNPAID', 'FOR RELEASE', 'RELEASED']
        : ['AVAILABLE', 'FOR RELEASE'];

    final filtered = _filterBales(bales);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSummary(bales),
        const SizedBox(height: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFilters(brands, statuses, poNumbers),
                const SizedBox(height: 12),
                Expanded(child: _buildTable(filtered)),
                const Divider(height: 12),
                Text(
                  'Showing ${filtered.length} of '
                  '${bales.length} records',
                  style: const TextStyle(color: _gray, fontSize: 11),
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

    final inventoryState = ref.watch(inventoryBalesProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Monitor stock and bale availability',
                  style: TextStyle(color: _gray, fontSize: 13),
                ),
              ),
              OutlinedButton.icon(
                onPressed: inventoryState.isLoading ? null : _refresh,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: inventoryState.when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 40,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text('Unable to load inventory records.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _refresh,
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
