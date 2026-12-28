import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../sales_transaction/domain/entities/sales_transaction.dart';
import '../../domain/entities/sales_history_page.dart';
import '../../domain/entities/sales_history_query.dart';
import '../providers/sales_history_provider.dart';
import '../dialogs/sales_history_details_dialog.dart';

class SalesHistoryScreen extends ConsumerStatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  ConsumerState<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends ConsumerState<SalesHistoryScreen> {
  // ==================================================
  // STATE
  // ==================================================

  final _searchController = TextEditingController();

  DateTime? _dateFrom;
  DateTime? _dateTo;

  String _status = 'ALL';
  String? _filterError;

  SalesHistoryQuery _query = const SalesHistoryQuery();

  static const _statuses = [
    'ALL',
    'UNPAID',
    'FOR RELEASE',
    'RELEASED',
    'CANCELLED',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ==================================================
  // FORMATTERS
  // ==================================================

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$month/$day/${date.year}';
  }

  String _money(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return '₱$whole.${parts.last}';
  }

  // ==================================================
  // FILTERS AND PAGINATION
  // ==================================================

  Future<void> _pickDate({required bool from}) async {
    final selected = await showDatePicker(
      context: context,

      initialDate: (from ? _dateFrom : _dateTo) ?? DateTime.now(),

      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (from) {
        _dateFrom = selected;
      } else {
        _dateTo = selected;
      }

      _filterError = null;
    });
  }

  void _applyFilters() {
    if (_dateFrom != null && _dateTo != null && _dateFrom!.isAfter(_dateTo!)) {
      setState(() {
        _filterError = 'Date From must not be after Date To.';
      });

      return;
    }

    final nextQuery = SalesHistoryQuery(
      search: _searchController.text.trim(),
      dateFrom: _dateFrom,
      dateTo: _dateTo,
      transactionStatus: _status,
    );

    setState(() {
      _filterError = null;
      _query = nextQuery;
    });

    ref.invalidate(salesHistoryProvider(nextQuery));
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _dateFrom = null;
      _dateTo = null;

      _status = 'ALL';
      _filterError = null;

      _query = const SalesHistoryQuery();
    });

    ref.invalidate(salesHistoryProvider(_query));
  }

  void _changePage(int pageIndex) {
    if (pageIndex < 0) return;

    setState(() {
      _query = SalesHistoryQuery(
        search: _query.search,
        dateFrom: _query.dateFrom,
        dateTo: _query.dateTo,
        transactionStatus: _query.transactionStatus,
        pageIndex: pageIndex,
        pageSize: _query.pageSize,
      );
    });
  }

  // ==================================================
  // MAIN SCREEN
  // ==================================================

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(salesHistoryProvider(_query));

    return Padding(
      padding: const EdgeInsets.all(4),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          _buildFilters(loading: history.isLoading),

          const SizedBox(height: 6),

          Expanded(
            child: _buildCard(
              child: history.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : history.when(
                      data: _buildResults,

                      loading: () =>
                          const Center(child: CircularProgressIndicator()),

                      error: (error, stackTrace) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,

                          children: [
                            const Text('Unable to load sales history.'),

                            const SizedBox(height: 8),

                            OutlinedButton(
                              onPressed: () =>
                                  ref.invalidate(salesHistoryProvider(_query)),

                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // COMPACT CARD
  // ==================================================

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(6),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),

        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),

      child: child,
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,

      labelStyle: const TextStyle(fontSize: 12),

      border: const OutlineInputBorder(),
      isDense: true,

      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    );
  }

  // ==================================================
  // COMPACT FILTER TOOLBAR
  // ==================================================

  Widget _buildFilters({required bool loading}) {
    final outlinedStyle = OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      minimumSize: const Size(0, 36),

      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),

      textStyle: const TextStyle(fontSize: 12),
    );

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,

            crossAxisAlignment: WrapCrossAlignment.center,

            children: [
              SizedBox(
                width: 200,

                child: TextField(
                  controller: _searchController,

                  decoration: _inputDecoration('Search transaction'),

                  style: const TextStyle(fontSize: 12),

                  onSubmitted: (_) => _applyFilters(),
                ),
              ),

              OutlinedButton.icon(
                style: outlinedStyle,

                onPressed: () => _pickDate(from: true),

                icon: const Icon(Icons.calendar_today, size: 16),

                label: Text(
                  _dateFrom == null
                      ? 'Date From'
                      : 'From: ${_formatDate(_dateFrom!)}',
                ),
              ),

              OutlinedButton.icon(
                style: outlinedStyle,

                onPressed: () => _pickDate(from: false),

                icon: const Icon(Icons.calendar_today, size: 16),

                label: Text(
                  _dateTo == null ? 'Date To' : 'To: ${_formatDate(_dateTo!)}',
                ),
              ),

              SizedBox(
                width: 145,

                child: InputDecorator(
                  decoration: _inputDecoration('Status'),

                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _status,

                      isExpanded: true,
                      isDense: true,

                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF1E293B),
                      ),

                      items: _statuses.map((status) {
                        return DropdownMenuItem<String>(
                          value: status,
                          child: Text(status),
                        );
                      }).toList(),

                      onChanged: (value) {
                        if (value == null) return;

                        setState(() => _status = value);
                      },
                    ),
                  ),
                ),
              ),

              FilledButton.icon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 36),

                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),

                  textStyle: const TextStyle(fontSize: 12),
                ),

                onPressed: _applyFilters,

                icon: const Icon(Icons.search, size: 16),

                label: const Text('Search'),
              ),

              OutlinedButton(
                style: outlinedStyle,

                onPressed: _clearFilters,

                child: const Text('Clear'),
              ),

              IconButton(
                tooltip: 'Refresh',

                visualDensity: VisualDensity.compact,

                onPressed: loading
                    ? null
                    : () => ref.invalidate(salesHistoryProvider(_query)),

                icon: const Icon(
                  Icons.refresh,
                  size: 20,
                  color: Color(0xFF2563EB),
                ),
              ),
            ],
          ),

          if (_filterError != null) ...[
            const SizedBox(height: 8),

            Text(
              _filterError!,

              style: const TextStyle(color: Color(0xFFDC2626)),
            ),
          ],
        ],
      ),
    );
  }

  // ==================================================
  // SALES HISTORY RESULTS
  // ==================================================

  Widget _buildResults(SalesHistoryPage page) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        Expanded(
          child: page.transactions.isEmpty
              ? const Center(child: Text('No sales transactions found.'))
              : _buildTable(page.transactions),
        ),

        const Divider(height: 8),

        Row(
          children: [
            Expanded(
              child: Text(
                'Page ${_query.pageIndex + 1}  •  '
                '${page.transactions.length} record(s)',

                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ),

            OutlinedButton(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,

                textStyle: const TextStyle(fontSize: 12),
              ),

              onPressed: _query.pageIndex == 0
                  ? null
                  : () => _changePage(_query.pageIndex - 1),

              child: const Text('Previous'),
            ),

            const SizedBox(width: 8),

            OutlinedButton(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,

                textStyle: const TextStyle(fontSize: 12),
              ),

              onPressed: page.hasMore
                  ? () => _changePage(_query.pageIndex + 1)
                  : null,

              child: const Text('Next'),
            ),
          ],
        ),
      ],
    );
  }

  // ==================================================
  // COMPACT SALES HISTORY TABLE
  // ==================================================

  Widget _buildTable(List<SalesTransaction> transactions) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,

            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),

              child: DataTable(
                headingRowHeight: 32,
                dataRowMinHeight: 32,
                dataRowMaxHeight: 32,

                columnSpacing: 12,
                horizontalMargin: 8,
                dividerThickness: 0.5,

                headingTextStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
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
                  DataColumn(label: Text('Transaction No.')),

                  DataColumn(label: Text('Date')),

                  DataColumn(label: Text('Customer')),

                  DataColumn(label: Text('Staff')),

                  DataColumn(label: Text('Bales'), numeric: true),

                  DataColumn(label: Text('Total Amount'), numeric: true),

                  DataColumn(label: Text('Payment')),

                  DataColumn(label: Text('Status')),

                  DataColumn(label: Text('Invoice No.')),

                  DataColumn(label: Text('Action')),
                ],

                rows: List.generate(transactions.length, (index) {
                  final transaction = transactions[index];

                  return DataRow(
                    color: WidgetStateProperty.all(
                      index.isEven ? Colors.white : const Color(0xFFF8FAFC),
                    ),

                    cells: [
                      DataCell(Text(transaction.transactionNumber)),

                      DataCell(Text(_formatDate(transaction.transactionDate))),

                      DataCell(Text(transaction.customerName)),

                      DataCell(Text(transaction.createdByName)),

                      DataCell(Text('${transaction.totalBales}')),

                      DataCell(Text(_money(transaction.totalAmount))),

                      DataCell(_statusLabel(transaction.paymentStatus)),

                      DataCell(_statusLabel(transaction.transactionStatus)),

                      DataCell(Text(transaction.invoiceNumber ?? '—')),

                      DataCell(
                        IconButton(
                          tooltip: 'View Details',

                          visualDensity: VisualDensity.compact,

                          padding: const EdgeInsets.all(4),

                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 28,
                          ),

                          onPressed: () {
                            showDialog<void>(
                              context: context,

                              builder: (_) => SalesHistoryDetailsDialog(
                                transactionId: transaction.id,
                              ),
                            );
                          },

                          icon: const Icon(
                            Icons.visibility_outlined,
                            color: Color(0xFF2563EB),
                            size: 18,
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

  // ==================================================
  // STATUS LABELS
  // ==================================================

  Widget _statusLabel(String status) {
    final Color color;

    switch (status) {
      case 'PAID':
      case 'RELEASED':
        color = const Color(0xFF16A34A);
        break;

      case 'UNPAID':
        color = const Color(0xFFD97706);
        break;

      case 'FOR RELEASE':
        color = const Color(0xFF2563EB);
        break;

      case 'CANCELLED':
        color = const Color(0xFFDC2626);
        break;

      default:
        color = const Color(0xFF64748B);
    }

    return Text(
      status,

      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    );
  }
}
