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
  static const borderColor = Color(0xFFE2E8F0);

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

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Manage purchases and receiving records',
            style: TextStyle(fontSize: 13, color: secondaryText),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Refresh', style: TextStyle(fontSize: 12)),
        ),
        if (widget.isOwner) ...[
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _openCreatePurchaseOrder,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create PO', style: TextStyle(fontSize: 12)),
          ),
        ],
      ],
    );
  }

  Widget _buildToolbar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            style: const TextStyle(fontSize: 12),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search PO or supplier...',
              hintStyle: TextStyle(fontSize: 12),
              prefixIcon: Icon(Icons.search, size: 18),
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: null,
          icon: Icon(Icons.calendar_today_outlined, size: 16),
          label: Text('Date Range', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Widget _buildTable(List<PurchaseOrder> orders) {
    if (orders.isEmpty) {
      return const Center(
        child: Text(
          'No Purchase Orders found',
          style: TextStyle(fontSize: 13, color: secondaryText),
        ),
      );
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
                  color: primaryText,
                ),
                dataTextStyle: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF334155),
                ),
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF1F5F9),
                ),
                columns: [
                  const DataColumn(label: Text('PO Number')),
                  const DataColumn(label: Text('Order Date')),
                  const DataColumn(label: Text('Supplier')),
                  if (widget.isOwner)
                    const DataColumn(label: Text('Ordered'), numeric: true),
                  const DataColumn(label: Text('Received'), numeric: true),
                  const DataColumn(label: Text('Action')),
                ],
                rows: List.generate(orders.length, (index) {
                  final order = orders[index];

                  return DataRow(
                    color: WidgetStateProperty.all(
                      index.isEven ? Colors.white : const Color(0xFFF8FAFC),
                    ),
                    cells: [
                      DataCell(Text(order.poNumber)),
                      DataCell(Text(_formatDate(order.orderDate))),
                      DataCell(Text(order.supplierName)),
                      if (widget.isOwner)
                        DataCell(Text(order.totalOrdered?.toString() ?? '—')),
                      DataCell(Text(order.totalReceived.toString())),
                      DataCell(
                        IconButton(
                          tooltip: 'View Purchase Order',
                          onPressed: () => _openPurchaseOrderDetails(order),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          icon: const Icon(
                            Icons.visibility_outlined,
                            size: 18,
                            color: primaryBlue,
                          ),
                        ),
                      ),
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

  Widget _buildPurchaseOrderTable(List<PurchaseOrder> orders) {
    final search = _searchController.text.trim().toLowerCase();

    final filteredOrders = orders.where((order) {
      return order.poNumber.toLowerCase().contains(search) ||
          order.supplierName.toLowerCase().contains(search);
    }).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildToolbar(),
          const SizedBox(height: 12),
          Expanded(child: _buildTable(filteredOrders)),
          const Divider(height: 12),
          Text(
            'Showing ${filteredOrders.length} of '
            '${orders.length} records',
            style: const TextStyle(color: secondaryText, fontSize: 11),
          ),
        ],
      ),
    );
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
          Expanded(
            child: purchaseOrders.when(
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
              data: _buildPurchaseOrderTable,
            ),
          ),
        ],
      ),
    );
  }
}
