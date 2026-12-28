import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/sales_history_details.dart';
import '../providers/sales_history_provider.dart';
import '../widgets/sales_history_cancel_action.dart';
import '../../../sales_invoice/presentation/widgets/sales_invoice_action.dart';

class SalesHistoryDetailsDialog extends ConsumerWidget {
  final String transactionId;

  const SalesHistoryDetailsDialog({super.key, required this.transactionId});

  // ==================================================
  // MAIN DIALOG
  // ==================================================

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(salesHistoryDetailsProvider(transactionId));

    final invoiceTransaction = details.isLoading
        ? null
        : details.asData?.value.transaction;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,

      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),

      titlePadding: const EdgeInsets.fromLTRB(12, 10, 12, 4),

      title: const Text(
        'Sales Transaction Details',

        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),

      contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),

      actionsPadding: const EdgeInsets.fromLTRB(12, 4, 12, 8),

      content: SizedBox(
        width: 930,

        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.75,
          ),

          child: details.isLoading
              ? const SizedBox(
                  height: 120,

                  child: Center(child: CircularProgressIndicator()),
                )
              : details.when(
                  data: (data) =>
                      SingleChildScrollView(child: _buildDetails(data)),

                  loading: () => const SizedBox(
                    height: 120,

                    child: Center(child: CircularProgressIndicator()),
                  ),

                  error: (error, stackTrace) => SizedBox(
                    height: 120,

                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        const Text('Unable to load transaction details.'),

                        const SizedBox(height: 8),

                        OutlinedButton(
                          onPressed: () => ref.invalidate(
                            salesHistoryDetailsProvider(transactionId),
                          ),

                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),

      actions: [
        SalesHistoryCancelAction(transactionId: transactionId),

        SalesInvoiceAction(
          transactionId: invoiceTransaction?.id,

          invoiceNumber: invoiceTransaction?.invoiceNumber,

          paymentStatus: invoiceTransaction?.paymentStatus,

          transactionStatus: invoiceTransaction?.transactionStatus,
        ),

        OutlinedButton(
          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),

          onPressed: () => Navigator.of(context).pop(),

          child: const Text('Close'),
        ),
      ],
    );
  }

  // ==================================================
  // TRANSACTION INFORMATION
  // ==================================================

  Widget _buildDetails(SalesHistoryDetails details) {
    final transaction = details.transaction;
    final payment = details.payment;
    final release = details.release;
    final cancellation = details.cancellation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        _section(
          'Transaction Information',

          _fields([
            _field('Transaction No.', transaction.transactionNumber),

            _field('Date', _date(transaction.transactionDate)),

            _field('Customer', transaction.customerName),

            _field('Contact No.', transaction.contactNumber ?? '—'),

            _field('Staff', transaction.createdByName),

            _field('Invoice No.', transaction.invoiceNumber ?? '—'),

            _field(
              'Payment Status',
              transaction.paymentStatus,
              color: _statusColor(transaction.paymentStatus),
            ),

            _field(
              'Transaction Status',
              transaction.transactionStatus,
              color: _statusColor(transaction.transactionStatus),
            ),

            _field('Total Bales', '${transaction.totalBales}'),

            _field('Total Amount', _money(transaction.totalAmount)),
          ]),
        ),

        const SizedBox(height: 4),

        _section('Order Items', _buildItems(details.items)),

        if (details.canViewPaymentDetails) ...[
          const SizedBox(height: 4),

          _section(
            'Payment Information',

            payment == null
                ? const Text('No payment record.')
                : _fields([
                    _field('Payment Method', payment.paymentMethod),

                    _field('Amount Paid', _money(payment.amountPaid)),

                    _field('Cash Received', _money(payment.cashReceived)),

                    _field('Change', _money(payment.changeAmount)),

                    _field('Reference No.', payment.referenceNumber ?? '—'),

                    _field('Recorded By', payment.recordedByName ?? '—'),

                    _field('Paid At', _dateTime(payment.paidAt)),
                  ]),
          ),
        ],

        const SizedBox(height: 4),

        _section(
          'Release Information',

          release == null
              ? const Text('No release record.')
              : _fields([
                  _field('Delivery Method', release.deliveryMethod ?? '—'),

                  _field('Receiver Name', release.receiverName ?? '—'),

                  _field('Date Released', _date(release.dateReleased)),

                  _field('Released By', release.releasedByName ?? '—'),

                  _field('Released At', _dateTime(release.releasedAt)),
                ]),
        ),

        if (details.canViewPaymentDetails && cancellation != null) ...[
          const SizedBox(height: 4),

          _section(
            'Cancellation Information',

            _fields([
              _field('Cancelled By', cancellation.cancelledByName ?? '—'),

              _field('Cancelled At', _dateTime(cancellation.cancelledAt)),

              _field(
                'Reason',
                cancellation.cancellationReason ?? '—',
                width: 400,
              ),
            ]),
          ),
        ],
      ],
    );
  }

  // ==================================================
  // COMPACT ITEMS TABLE
  // ==================================================

  Widget _buildItems(List<SalesHistoryItem> items) {
    if (items.isEmpty) {
      return const Text('No saved bale items.');
    }

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,

        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),

          child: DataTable(
            headingRowHeight: 30,
            dataRowMinHeight: 30,
            dataRowMaxHeight: 36,

            columnSpacing: 10,
            horizontalMargin: 6,

            dividerThickness: 0.5,

            headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),

            headingTextStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),

            dataTextStyle: const TextStyle(fontSize: 12),

            columns: const [
              DataColumn(label: Text('Brand')),

              DataColumn(label: Text('Mat Code')),

              DataColumn(label: Text('Bale Code')),

              DataColumn(label: Text('Description')),

              DataColumn(label: Text('Qty'), numeric: true),

              DataColumn(label: Text('Unit Price'), numeric: true),

              DataColumn(label: Text('Subtotal'), numeric: true),
            ],

            rows: List.generate(items.length, (index) {
              final item = items[index];

              return DataRow(
                color: WidgetStateProperty.all(
                  index.isEven ? Colors.white : const Color(0xFFF8FAFC),
                ),

                cells: [
                  DataCell(Text(item.brand)),

                  DataCell(Text(item.matCode)),

                  DataCell(Text(item.baleCode)),

                  DataCell(
                    Tooltip(
                      message: item.description,

                      child: SizedBox(
                        width: 160,

                        child: Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),

                  DataCell(Text('${item.quantity}')),

                  DataCell(Text(_money(item.unitPrice))),

                  DataCell(Text(_money(item.subtotal))),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  // ==================================================
  // COMPACT SECTIONS
  // ==================================================

  Widget _section(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(6),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),

        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          Text(
            title,

            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),

          const SizedBox(height: 4),

          child,
        ],
      ),
    );
  }

  Widget _fields(List<Widget> fields) {
    return Wrap(spacing: 8, runSpacing: 4, children: fields);
  }

  Widget _field(
    String label,
    String value, {
    Color? color,
    double width = 160,
  }) {
    return SizedBox(
      width: width,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            label,

            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),

          Text(
            value,

            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color ?? const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // FORMATTERS
  // ==================================================

  String _date(DateTime? date) {
    if (date == null) return '—';

    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  String _dateTime(DateTime? date) {
    if (date == null) return '—';

    final local = date.toLocal();

    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '${_date(local)} $hour:$minute';
  }

  String _money(double? amount) {
    if (amount == null) return '—';

    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return '₱$whole.${parts.last}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'PAID':
      case 'RELEASED':
        return const Color(0xFF16A34A);

      case 'UNPAID':
        return const Color(0xFFD97706);

      case 'FOR RELEASE':
        return const Color(0xFF2563EB);

      case 'CANCELLED':
        return const Color(0xFFDC2626);

      default:
        return const Color(0xFF64748B);
    }
  }
}
