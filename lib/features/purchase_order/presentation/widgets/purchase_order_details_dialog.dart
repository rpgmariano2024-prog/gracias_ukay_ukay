import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/purchase_order_details.dart';
import '../providers/purchase_order_provider.dart';
import 'edit_purchase_order_dialog.dart';
import 'receive_purchase_order_dialog.dart';

class PurchaseOrderDetailsDialog extends ConsumerWidget {
  final String purchaseOrderId;
  final bool isOwner;
  final bool canReceive;

  const PurchaseOrderDetailsDialog({
    super.key,
    required this.purchaseOrderId,
    required this.isOwner,
    this.canReceive = false,
  });

  static const primaryBlue = Color(0xFF2563EB);
  static const secondaryText = Color(0xFF64748B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (purchaseOrderId: purchaseOrderId, isOwner: isOwner);

    final details = ref.watch(purchaseOrderDetailsProvider(args));

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      title: const Row(
        children: [
          Icon(Icons.assignment_outlined, color: primaryBlue),
          SizedBox(width: 12),
          Expanded(child: Text('Purchase Order Details')),
        ],
      ),
      content: SizedBox(
        width: 950,
        child: details.when(
          loading: () => const SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => SizedBox(
            height: 180,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Unable to load purchase order details.'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.invalidate(purchaseOrderDetailsProvider(args)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (data) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: _buildDetails(data),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (isOwner)
          OutlinedButton.icon(
            onPressed: () async {
              final details = await ref.read(
                purchaseOrderDetailsProvider(args).future,
              );

              if (!context.mounted) return;

              await showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (context) => EditPurchaseOrderDialog(details: details),
              );
            },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit PO'),
          ),
        if ((isOwner || canReceive) &&
            details.asData?.value.isComplete == false)
          FilledButton.icon(
            onPressed: details.isLoading || details.hasError
                ? null
                : () async {
                    try {
                      final currentDetails = await ref.read(
                        purchaseOrderDetailsProvider(args).future,
                      );

                      if (!context.mounted) return;

                      final saved = await showDialog<bool>(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => ReceivePurchaseOrderDialog(
                          details: currentDetails,
                          isOwner: isOwner,
                        ),
                      );

                      if (!context.mounted) return;

                      if (saved == true) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Receiving saved successfully.'),
                          ),
                        );
                      }
                    } catch (error) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Unable to open Receive Items.'),
                        ),
                      );
                    }
                  },
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Receive Items'),
          ),
      ],
    );
  }

  Widget _buildDetails(PurchaseOrderDetails details) {
    final order = details.order;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: _buildInfo('PO Number', order.poNumber)),
            Expanded(
              child: _buildInfo('Order Date', _formatDate(order.orderDate)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildInfo('Supplier Name', order.supplierName),
        const SizedBox(height: 24),
        Row(
          children: [
            if (isOwner) ...[
              Expanded(
                child: _buildSummary(
                  'Total Ordered',
                  order.totalOrdered?.toString() ?? '—',
                  const Color(0xFFEFF6FF),
                  primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: _buildSummary(
                'Total Received',
                '${order.totalReceived}',
                const Color(0xFFF0FDF4),
                const Color(0xFF16A34A),
              ),
            ),
            if (isOwner) ...[
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummary(
                  'Total Purchase Cost',
                  order.totalPurchaseCost == null
                      ? '—'
                      : _formatAmount(order.totalPurchaseCost!),
                  const Color(0xFFF1F5F9),
                  const Color(0xFF1E293B),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Purchase Order Items',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _buildItemsTable(details.items),
        const SizedBox(height: 20),
        _buildInfo(
          'Remarks',
          order.remarks == null || order.remarks!.trim().isEmpty
              ? '—'
              : order.remarks!,
        ),
      ],
    );
  }

  Widget _buildInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: secondaryText)),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildSummary(
    String label,
    String value,
    Color background,
    Color foreground,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: secondaryText, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsTable(List<PurchaseOrderItemDetails> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),
              columns: [
                const DataColumn(label: Text('Brand')),
                const DataColumn(label: Text('Mat Code')),
                const DataColumn(label: Text('Description')),
                if (isOwner)
                  const DataColumn(label: Text('Ordered'), numeric: true),
                const DataColumn(label: Text('Received'), numeric: true),
              ],
              rows: items.map((item) {
                return DataRow(
                  cells: [
                    DataCell(Text(item.brand)),
                    DataCell(Text(item.matCode)),
                    DataCell(Text(item.description)),
                    if (isOwner)
                      DataCell(Text(item.qtyOrdered?.toString() ?? '—')),
                    DataCell(Text('${item.qtyReceived}')),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  String _formatAmount(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

    return '₱$whole.${parts[1]}';
  }
}
