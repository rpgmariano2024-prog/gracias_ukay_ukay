import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product_bale.dart';
import '../providers/product_master_provider.dart';
import '../dialogs/set_selling_price_dialog.dart';

enum _PricingFilter { all, priced, unpriced }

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
  static const _gray = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  final _searchController = TextEditingController();

  String _search = '';
  String _brand = '';
  String _status = '';
  String _poNumber = '';

  _PricingFilter _pricingFilter = _PricingFilter.all;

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
  // PRODUCT FILTERS
  // ==================================================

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

      final matchesPricing =
          !widget.isOwner ||
          (switch (_pricingFilter) {
            _PricingFilter.all => true,
            _PricingFilter.priced => bale.isPriced,
            _PricingFilter.unpriced => !bale.isPriced,
          });

      return matchesSearch &&
          matchesBrand &&
          matchesStatus &&
          matchesPO &&
          matchesPricing;
    }).toList();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();

      _search = '';
      _brand = '';
      _status = '';
      _poNumber = '';

      _pricingFilter = _PricingFilter.all;
    });
  }

  void _refresh() {
    _clearFilters();

    ref.invalidate(productBalesProvider(widget.isOwner));
  }

  // ==================================================
  // SET SELLING PRICE - OWNER ONLY
  // ==================================================

  Future<void> _openPricingDialog() async {
    if (!widget.isOwner) return;

    final productState = ref.read(productBalesProvider(true));

    if (productState.isLoading || productState.hasError) {
      return;
    }

    final bales = productState.asData?.value ?? <ProductBale>[];

    if (bales.isEmpty) {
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

  void _selectPricingFilter(_PricingFilter filter) {
    if (filter == _PricingFilter.all) {
      _clearFilters();

      return;
    }

    setState(() {
      _pricingFilter = filter;
      _status = '';
    });
  }

  // ==================================================
  // SUMMARY CARD
  // ==================================================

  Widget _summaryCard({
    required String label,
    required int value,
    required Color color,
    required _PricingFilter filter,
  }) {
    final selected = _pricingFilter == filter;

    final radius = BorderRadius.circular(8);

    return Expanded(
      child: Semantics(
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
            onTap: () => _selectPricingFilter(filter),

            child: SizedBox(
              height: 44,

              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9),

                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,

                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: selected ? color : _gray,
                        ),
                      ),
                    ),

                    const SizedBox(width: 4),

                    Text(
                      value.toString(),

                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==================================================
  // PRODUCT SUMMARY - OWNER ONLY
  // ==================================================

  Widget _buildSummary(List<ProductBale> bales) {
    final priced = bales.where((bale) => bale.isPriced).length;

    final unpriced = bales.length - priced;

    final cards = Row(
      children: [
        _summaryCard(
          label: 'Total Bales',
          value: bales.length,
          color: _blue,
          filter: _PricingFilter.all,
        ),

        const SizedBox(width: 6),

        _summaryCard(
          label: 'Priced',
          value: priced,
          color: _green,
          filter: _PricingFilter.priced,
        ),

        const SizedBox(width: 6),

        _summaryCard(
          label: 'Unpriced',
          value: unpriced,
          color: _orange,
          filter: _PricingFilter.unpriced,
        ),
      ],
    );

    final actions = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,

      children: [
        IconButton(
          tooltip: 'Refresh',
          visualDensity: VisualDensity.compact,
          onPressed: _refresh,

          icon: const Icon(Icons.refresh, size: 20, color: _blue),
        ),

        FilledButton.icon(
          onPressed: _openPricingDialog,

          style: FilledButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),

          icon: const Icon(Icons.sell_outlined, size: 16),

          label: const Text(
            'Set Selling Price',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return Row(
            children: [
              Expanded(child: cards),

              const SizedBox(width: 8),

              actions,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            cards,

            const SizedBox(height: 6),

            Align(alignment: Alignment.centerRight, child: actions),
          ],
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

  Widget _buildFilters(
    List<String> brands,
    List<String> statuses,
    List<String> poNumbers,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth >= 760;

        final searchField = TextField(
          controller: _searchController,

          style: const TextStyle(fontSize: 12),

          decoration: InputDecoration(
            hintText: 'Search product...',

            hintStyle: const TextStyle(fontSize: 12),

            prefixIcon: const Icon(Icons.search, size: 18),

            prefixIconConstraints: const BoxConstraints(
              minWidth: 32,
              minHeight: 32,
            ),

            border: const OutlineInputBorder(),

            isDense: true,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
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

              const SizedBox(width: 8),

              Expanded(child: brandFilter),

              const SizedBox(width: 8),

              Expanded(child: statusFilter),

              const SizedBox(width: 8),

              Expanded(flex: 2, child: poFilter),

              const SizedBox(width: 8),

              clearButton,

              if (!widget.isOwner) refreshButton,
            ],
          );
        }

        return Column(
          children: [
            searchField,

            const SizedBox(height: 4),

            Wrap(
              spacing: 8,
              runSpacing: 8,

              crossAxisAlignment: WrapCrossAlignment.center,

              children: [
                SizedBox(width: 130, child: brandFilter),

                SizedBox(width: 130, child: statusFilter),

                SizedBox(width: 160, child: poFilter),

                clearButton,

                if (!widget.isOwner) refreshButton,
              ],
            ),
          ],
        );
      },
    );
  }

  // ==================================================
  // PRODUCT STATUS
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
  // PRODUCT MASTER TABLE
  // ==================================================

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
  // PRODUCT MASTER CONTENT
  // ==================================================

  Widget _buildContent(List<ProductBale> bales) {
    final brands = _uniqueValues(bales.map((bale) => bale.brand));

    final statuses = _uniqueValues(bales.map((bale) => bale.status));

    final poNumbers = _uniqueValues(bales.map((bale) => bale.poNumber));

    final filtered = _filterBales(bales);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        if (widget.isOwner) ...[
          _buildSummary(bales),

          const SizedBox(height: 4),
        ],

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
                const Text(
                  'Product information and selling prices',

                  style: TextStyle(color: _gray, fontSize: 11),
                ),

                const SizedBox(height: 4),

                _buildFilters(brands, statuses, poNumbers),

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
  // MAIN PRODUCT MASTER SCREEN
  // ==================================================

  @override
  Widget build(BuildContext context) {
    if (!widget.isOwner && !widget.canView) {
      return const Center(child: Text('Access denied.'));
    }

    final productState = ref.watch(productBalesProvider(widget.isOwner));

    return Padding(
      padding: EdgeInsets.zero,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Expanded(
            child: productState.when(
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

                    const Text('Unable to load product records.'),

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
