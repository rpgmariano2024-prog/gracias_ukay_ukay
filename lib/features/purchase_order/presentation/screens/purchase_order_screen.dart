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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildToolbar(),
          const SizedBox(height: 20),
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

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.assignment_outlined, size: 32, color: primaryBlue),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Purchase Order',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              Text(
                'Manage purchases and receiving records',
                style: TextStyle(fontSize: 13, color: secondaryText),
              ),
            ],
          ),
        ),
        if (widget.isOwner)
          FilledButton.icon(
            onPressed: _openCreatePurchaseOrder,
            icon: const Icon(Icons.add),
            label: const Text('Create PO'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
          ),
      ],
    );
  }

  Widget _buildToolbar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search PO or supplier...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.calendar_today_outlined),
          label: const Text('Date Range'),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: _refresh,
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
        ),
      ],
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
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
                : SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: MediaQuery.sizeOf(context).width > 1100
                              ? MediaQuery.sizeOf(context).width - 340
                              : 760,
                        ),
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            const Color(0xFFF8FAFC),
                          ),
                          columns: [
                            DataColumn(label: Text('PO Number')),
                            DataColumn(label: Text('Order Date')),
                            DataColumn(label: Text('Supplier')),
                            if (widget.isOwner)
                              DataColumn(label: Text('Ordered'), numeric: true),
                            DataColumn(label: Text('Received'), numeric: true),
                            DataColumn(label: Text('Action')),
                          ],
                          rows: filteredOrders.map((order) {
                            return DataRow(
                              cells: [
                                DataCell(Text(order.poNumber)),
                                DataCell(Text(_formatDate(order.orderDate))),
                                DataCell(Text(order.supplierName)),
                                if (widget.isOwner)
                                  DataCell(
                                    Text(order.totalOrdered?.toString() ?? '—'),
                                  ),
                                DataCell(Text(order.totalReceived.toString())),
                                DataCell(
                                  IconButton(
                                    tooltip: 'View Purchase Order',
                                    onPressed: () =>
                                        _openPurchaseOrderDetails(order),
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      color: primaryBlue,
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
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  '${filteredOrders.length} records',
                  style: const TextStyle(color: secondaryText),
                ),
                const Spacer(),
                const Text('Purchase Orders'),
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
