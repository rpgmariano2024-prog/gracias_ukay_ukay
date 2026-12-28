import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/inventory_bale.dart';
import '../providers/inventory_provider.dart';

enum _InventoryFilter {
  all,
  warehouse,
  available,
  unpriced,
  unpaid,
  forRelease,
  released,
}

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
  String _poNumber = '';

  _InventoryFilter _inventoryFilter = _InventoryFilter.all;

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

  // ==================================================
  // INVENTORY FILTERS
  // ==================================================

  List<InventoryBale> _filterBales(List<InventoryBale> bales) {
    final keyword = _search.trim().toLowerCase();

    return bales.where((bale) {
      final matchesSearch =
          keyword.isEmpty ||
          bale.matCode.toLowerCase().contains(keyword) ||
          bale.baleCode.toLowerCase().contains(keyword) ||
          bale.description.toLowerCase().contains(keyword);

      final matchesBrand = _brand.isEmpty || bale.brand == _brand;

      final matchesStatus = switch (_inventoryFilter) {
        _InventoryFilter.all => true,
        _InventoryFilter.warehouse => bale.isWarehouseStock,
        _InventoryFilter.available => bale.isAvailable,
        _InventoryFilter.unpriced => bale.isUnpriced,
        _InventoryFilter.unpaid => bale.isUnpaid,
        _InventoryFilter.forRelease => bale.isForRelease,
        _InventoryFilter.released => bale.isReleased,
      };

      final matchesPO = _poNumber.isEmpty || bale.poNumber == _poNumber;

      return matchesSearch && matchesBrand && matchesStatus && matchesPO;
    }).toList();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();

      _search = '';
      _brand = '';
      _poNumber = '';

      _inventoryFilter = _InventoryFilter.all;
    });
  }

  void _refresh() {
    _clearFilters();

    ref.invalidate(inventoryBalesProvider);
  }

  void _selectInventoryFilter(_InventoryFilter filter) {
    if (!widget.isOwner &&
        filter != _InventoryFilter.available &&
        filter != _InventoryFilter.forRelease &&
        filter != _InventoryFilter.all) {
      return;
    }

    if (filter == _InventoryFilter.all) {
      _clearFilters();

      return;
    }

    setState(() {
      _inventoryFilter = _inventoryFilter == filter
          ? _InventoryFilter.all
          : filter;
    });
  }

  // ==================================================
  // SUMMARY CARD
  // ==================================================

  Widget _summaryCard({
    required String label,
    required int value,
    required Color color,
    required _InventoryFilter filter,
  }) {
    final selected = _inventoryFilter == filter;

    final radius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      selected: selected,

      child: Material(
        color: selected ? color.withValues(alpha: 0.08) : Colors.white,

        shape: RoundedRectangleBorder(
          borderRadius: radius,

          side: BorderSide(
            color: selected ? color : _border,
            width: selected ? 1.5 : 1,
          ),
        ),

        child: InkWell(
          borderRadius: radius,

          onTap: () => _selectInventoryFilter(filter),

          child: SizedBox(
            height: 46,

            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,

                    child: Text(
                      label,

                      maxLines: 1,

                      style: TextStyle(
                        fontSize: 11,

                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,

                        color: selected ? color : _gray,
                      ),
                    ),
                  ),

                  const SizedBox(height: 2),

                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,

                        child: Text(
                          value.toString(),

                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==================================================
  // INVENTORY SUMMARY
  // ==================================================

  Widget _buildSummary(List<InventoryBale> bales) {
    final available = bales.where((b) => b.isAvailable).length;

    final forRelease = bales.where((b) => b.isForRelease).length;

    final cards = <Widget>[
      if (widget.isOwner) ...[
        _summaryCard(
          label: 'Total Received',
          filter: _InventoryFilter.all,
          value: bales.length,
          color: _blue,
        ),

        _summaryCard(
          label: 'Warehouse Stock',
          filter: _InventoryFilter.warehouse,
          value: bales.where((b) => b.isWarehouseStock).length,
          color: _blue,
        ),
      ],

      _summaryCard(
        label: 'Available Stock',
        filter: _InventoryFilter.available,
        value: available,
        color: _green,
      ),

      if (widget.isOwner) ...[
        _summaryCard(
          label: 'Unpriced',
          filter: _InventoryFilter.unpriced,
          value: bales.where((b) => b.isUnpriced).length,
          color: _orange,
        ),

        _summaryCard(
          label: 'Unpaid',
          filter: _InventoryFilter.unpaid,
          value: bales.where((b) => b.isUnpaid).length,
          color: _orange,
        ),
      ],

      _summaryCard(
        label: 'For Release',
        filter: _InventoryFilter.forRelease,
        value: forRelease,
        color: _blue,
      ),

      if (widget.isOwner)
        _summaryCard(
          label: 'Released',
          filter: _InventoryFilter.released,
          value: bales.where((b) => b.isReleased).length,
          color: _gray,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 6.0;

        final availableWidth = constraints.maxWidth;

        final cardWidth = widget.isOwner
            ? ((availableWidth - spacing * 6) / 7)
                  .clamp(100.0, double.infinity)
                  .toDouble()
            : 144.0;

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

  // ==================================================
  // FILTER DROPDOWN
  // ==================================================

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

        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

  // ==================================================
  // SEARCH AND FILTERS
  // ==================================================

  Widget _buildFilters(List<String> brands, List<String> poNumbers) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth >= 730;

        final searchField = TextField(
          controller: _searchController,

          style: const TextStyle(fontSize: 12),

          decoration: const InputDecoration(
            hintText: 'Search Mat Code, Bale Code, Description',

            hintStyle: TextStyle(fontSize: 12),

            prefixIcon: Icon(Icons.search, size: 18),

            prefixIconConstraints: BoxConstraints(minWidth: 32, minHeight: 32),

            border: OutlineInputBorder(),

            isDense: true,

            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),

          label: const Text('Clear', style: TextStyle(fontSize: 12)),
        );

        final refreshButton = IconButton(
          tooltip: 'Refresh',

          visualDensity: VisualDensity.compact,

          onPressed: _refresh,

          icon: const Icon(Icons.refresh, size: 20, color: _blue),
        );

        if (compact) {
          return Row(
            children: [
              Expanded(flex: 3, child: searchField),

              const SizedBox(width: 6),

              Expanded(child: brandFilter),

              const SizedBox(width: 6),

              Expanded(flex: 2, child: poFilter),

              const SizedBox(width: 6),

              clearButton,

              refreshButton,
            ],
          );
        }

        return Column(
          children: [
            searchField,

            const SizedBox(height: 4),

            Wrap(
              spacing: 6,
              runSpacing: 6,

              crossAxisAlignment: WrapCrossAlignment.center,

              children: [
                SizedBox(width: 130, child: brandFilter),

                SizedBox(width: 160, child: poFilter),

                clearButton,

                refreshButton,
              ],
            ),
          ],
        );
      },
    );
  }

  // ==================================================
  // INVENTORY STATUS
  // ==================================================

  Widget _statusLabel(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),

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

  // ==================================================
  // INVENTORY TABLE
  // ==================================================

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
                headingRowHeight: 34,
                dataRowMinHeight: 32,
                dataRowMaxHeight: 32,
                horizontalMargin: 10,
                columnSpacing: 14,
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

  // ==================================================
  // INVENTORY CONTENT
  // ==================================================

  Widget _buildContent(List<InventoryBale> bales) {
    final brands = _uniqueValues(bales.map((b) => b.brand));

    final poNumbers = _uniqueValues(bales.map((b) => b.poNumber));

    final filtered = _filterBales(bales);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Monitor stock and bale availability',

          style: TextStyle(color: _gray, fontSize: 11),
        ),

        const SizedBox(height: 4),

        _buildSummary(bales),

        const SizedBox(height: 4),

        Expanded(
          child: Container(
            padding: const EdgeInsets.all(6),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: BorderRadius.circular(10),

              border: Border.all(color: _border),
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                _buildFilters(brands, poNumbers),

                const SizedBox(height: 4),

                Expanded(child: _buildTable(filtered)),

                const Divider(height: 8),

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

  // ==================================================
  // MAIN INVENTORY SCREEN
  // ==================================================

  @override
  Widget build(BuildContext context) {
    if (!widget.isOwner && !widget.canView) {
      return const Center(child: Text('Access denied.'));
    }

    final inventoryState = ref.watch(inventoryBalesProvider);

    return Padding(
      padding: EdgeInsets.zero,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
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
