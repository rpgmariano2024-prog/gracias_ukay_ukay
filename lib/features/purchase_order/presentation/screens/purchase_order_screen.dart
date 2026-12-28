import '../widgets/create_purchase_order_dialog.dart';
import '../widgets/purchase_order_details_dialog.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/purchase_order.dart';
import '../providers/purchase_order_provider.dart';

class PurchaseOrderScreen extends ConsumerStatefulWidget {
  final bool isOwner;
  final bool canView;
  final bool canReceive;

  const PurchaseOrderScreen({
    super.key,
    required this.isOwner,
    this.canView = false,
    this.canReceive = false,
  });

  @override
  ConsumerState<PurchaseOrderScreen> createState() =>
      _PurchaseOrderScreenState();
}

class _PurchaseOrderScreenState extends ConsumerState<PurchaseOrderScreen> {
  final _searchController = TextEditingController();

  static const primaryBlue = Color(0xFF2563EB);
  static const primaryText = Color(0xFF1E293B);
  static const secondaryText = Color(0xFF64748B);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPurchaseOrderDetails(PurchaseOrder order) async {
    await showDialog<void>(
      context: context,
      builder: (context) => PurchaseOrderDetailsDialog(
        purchaseOrderId: order.id,
        isOwner: widget.isOwner,
        canReceive: widget.canReceive,
      ),
    );
  }

  Future<void> _openCreatePurchaseOrder() async {
    if (!widget.isOwner) return;

    final poNumber = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const CreatePurchaseOrderDialog(),
    );

    if (!mounted || poNumber == null) return;

    _refresh();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$poNumber successfully created.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _refresh() {
    ref.invalidate(purchaseOrdersProvider(widget.isOwner));
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOwner && !widget.canView) {
      return const Center(
        child: Text('You do not have permission to view Purchase Orders.'),
      );
    }

    final purchaseOrders = ref.watch(purchaseOrdersProvider(widget.isOwner));

    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildToolbar(),

          const SizedBox(height: 4),

          Expanded(
            child: purchaseOrders.when(
              loading: () => const Center(child: CircularProgressIndicator()),

              error: (error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),

                    const SizedBox(height: 12),

                    const Text('Unable to load Purchase Orders.'),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),

              data: (orders) => _buildPurchaseOrderTable(orders),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // SHARED COMPACT TOOLBAR
  // ==================================================

  Widget _buildToolbar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Search PO or supplier...',

              prefixIcon: const Icon(Icons.search, size: 18),

              prefixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
              ),

              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close, size: 16),
                    ),

              isDense: true,

              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),

              filled: true,
              fillColor: Colors.white,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        IconButton(
          onPressed: _refresh,
          tooltip: 'Refresh',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.refresh, size: 20, color: primaryBlue),
        ),

        if (widget.isOwner) ...[
          const SizedBox(width: 6),

          FilledButton.icon(
            onPressed: _openCreatePurchaseOrder,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create PO'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
          ),
        ],
      ],
    );
  }

  // ==================================================
  // SHARED COMPACT PURCHASE ORDER TABLE
  // ==================================================

  Widget _buildPurchaseOrderTable(List<PurchaseOrder> orders) {
    final search = _searchController.text.trim().toLowerCase();

    final filteredOrders = orders.where((order) {
      return order.poNumber.toLowerCase().contains(search) ||
          order.supplierName.toLowerCase().contains(search);
    }).toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Expanded(
            child: filteredOrders.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 56,
                          color: Color(0xFF94A3B8),
                        ),

                        SizedBox(height: 12),

                        Text(
                          'No Purchase Orders found',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                          ),
                          child: DataTable(
                            headingRowHeight: 34,
                            dataRowMinHeight: 32,
                            dataRowMaxHeight: 34,
                            columnSpacing: 20,
                            horizontalMargin: 12,

                            dataTextStyle: const TextStyle(
                              fontSize: 12,
                              color: primaryText,
                            ),

                            headingTextStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),

                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFFF8FAFC),
                            ),

                            columns: [
                              const DataColumn(label: Text('PO Number')),

                              const DataColumn(label: Text('Order Date')),

                              const DataColumn(label: Text('Supplier')),

                              if (widget.isOwner)
                                const DataColumn(
                                  label: Text('Ordered'),
                                  numeric: true,
                                ),

                              const DataColumn(
                                label: Text('Received'),
                                numeric: true,
                              ),

                              const DataColumn(label: Text('Action')),
                            ],

                            rows: filteredOrders.map((order) {
                              return DataRow(
                                cells: [
                                  DataCell(Text(order.poNumber)),

                                  DataCell(Text(_formatDate(order.orderDate))),

                                  DataCell(Text(order.supplierName)),

                                  if (widget.isOwner)
                                    DataCell(
                                      Text(
                                        order.totalOrdered?.toString() ?? '—',
                                      ),
                                    ),

                                  DataCell(
                                    Text(order.totalReceived.toString()),
                                  ),

                                  DataCell(
                                    IconButton(
                                      tooltip: 'View Purchase Order',

                                      onPressed: () =>
                                          _openPurchaseOrderDetails(order),

                                      visualDensity: VisualDensity.compact,

                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        color: primaryBlue,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),

          const Divider(height: 1),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Text(
                  '${filteredOrders.length} records',
                  style: const TextStyle(color: secondaryText, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }
}
