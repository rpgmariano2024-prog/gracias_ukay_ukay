import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/services/csv_download_service.dart';
import '../../data/services/sales_report_csv_generator.dart';
import '../../data/services/sold_item_report_csv_generator.dart';
import '../../domain/entities/sales_report.dart';
import '../../domain/entities/sales_report_query.dart';
import '../../domain/entities/sold_item_report.dart';
import '../providers/sales_report_provider.dart';
import '../providers/sold_item_report_provider.dart';

class SalesReportScreen extends ConsumerStatefulWidget {
  const SalesReportScreen({super.key});

  @override
  ConsumerState<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends ConsumerState<SalesReportScreen> {
  String _reportType = 'Sale Transaction Report';
  String _period = 'Daily';
  late DateTime _date;
  late DateTimeRange _customRange;
  SalesReportQuery? _query;

  static const _pageSize = 50;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    _date = DateTime(now.year, now.month, now.day);
    _customRange = DateTimeRange(start: _date, end: _date);
  }

  DateTimeRange get _range {
    switch (_period) {
      case 'Monthly':
        return DateTimeRange(
          start: DateTime(_date.year, _date.month, 1),
          end: DateTime(_date.year, _date.month + 1, 0),
        );
      case 'Yearly':
        return DateTimeRange(
          start: DateTime(_date.year, 1, 1),
          end: DateTime(_date.year, 12, 31),
        );
      case 'Custom Date Range':
        return _customRange;
      default:
        return DateTimeRange(start: _date, end: _date);
    }
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _money(double value) {
    final parts = value.toStringAsFixed(2).split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '₱$whole.${parts.last}';
  }

  void _resetResults() {
    _query = null;
    _page = 0;
  }

  Future<void> _pickDate() async {
    if (_period == 'Custom Date Range') {
      final range = await showDateRangePicker(
        context: context,
        initialDateRange: _customRange,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100, 12, 31),
      );

      if (!mounted || range == null) return;

      setState(() {
        _customRange = range;
        _resetResults();
      });
    } else {
      final date = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100, 12, 31),
        helpText: _period == 'Monthly'
            ? 'Select a date in the desired month'
            : _period == 'Yearly'
            ? 'Select a date in the desired year'
            : 'Select report date',
      );

      if (!mounted || date == null) return;

      setState(() {
        _date = date;
        _resetResults();
      });
    }
  }

  void _generate() {
    final range = _range;

    final query = SalesReportQuery(dateFrom: range.start, dateTo: range.end);

    setState(() {
      _query = query;
      _page = 0;
    });

    if (_reportType == 'Sale Transaction Report') {
      ref.invalidate(salesReportProvider(query));
    } else {
      ref.invalidate(soldItemReportProvider(query));
    }
  }

  void _download(Uint8List Function() generateBytes, String fileName) {
    try {
      downloadCsvFile(generateBytes(), fileName);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Download requested. Check browser downloads.'),
        ),
      );
    } catch (_) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to download CSV.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.asData?.value;

    if (auth.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user == null || !user.isActive || !user.isOwner) {
      return const Center(child: Text('Owner access required.'));
    }

    final query = _query;

    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCard(child: _buildFilters()),
          const SizedBox(height: 6),
          Expanded(
            child: _buildCard(
              child: query == null
                  ? const Center(
                      child: Text('Select report filters and click Generate.'),
                    )
                  : _buildReport(query),
            ),
          ),
        ],
      ),
    );
  }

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

  ButtonStyle get _outlinedStyle => OutlinedButton.styleFrom(
    visualDensity: VisualDensity.compact,
    minimumSize: const Size(0, 36),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    textStyle: const TextStyle(fontSize: 12),
  );

  ButtonStyle get _filledStyle => FilledButton.styleFrom(
    visualDensity: VisualDensity.compact,
    minimumSize: const Size(0, 36),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    textStyle: const TextStyle(fontSize: 12),
  );

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
    double width,
  ) {
    return SizedBox(
      width: width,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 12),
          isDense: true,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            isDense: true,
            style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
            items: options.map((option) {
              return DropdownMenuItem<String>(
                value: option,
                child: Text(option),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final range = _range;

    final dateLabel = range.start == range.end
        ? _formatDate(range.start)
        : '${_formatDate(range.start)} to ${_formatDate(range.end)}';

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _dropdown(
          'Report Type',
          _reportType,
          ['Sale Transaction Report', 'Sold Item Report'],
          (value) {
            if (value == null) return;

            setState(() {
              _reportType = value;
              _resetResults();
            });
          },
          210,
        ),
        _dropdown(
          'Period',
          _period,
          ['Daily', 'Monthly', 'Yearly', 'Custom Date Range'],
          (value) {
            if (value == null) return;

            setState(() {
              _period = value;
              _resetResults();
            });
          },
          170,
        ),
        OutlinedButton.icon(
          style: _outlinedStyle,
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_today, size: 16),
          label: Text(dateLabel),
        ),
        FilledButton.icon(
          style: _filledStyle,
          onPressed: _generate,
          icon: const Icon(Icons.assessment, size: 16),
          label: const Text('Generate'),
        ),
      ],
    );
  }

  Widget _buildReport(SalesReportQuery query) {
    if (_reportType == 'Sale Transaction Report') {
      final result = ref.watch(salesReportProvider(query));

      return result.when(
        skipLoadingOnRefresh: false,
        data: _buildDailySales,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _buildError(),
      );
    }

    final result = ref.watch(soldItemReportProvider(query));

    return result.when(
      skipLoadingOnRefresh: false,
      data: _buildSoldItems,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _buildError(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Unable to load report.'),
          const SizedBox(height: 8),
          OutlinedButton(
            style: _outlinedStyle,
            onPressed: _generate,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySales(SalesReport report) {
    final s = report.summary;

    return _buildResults(
      summary: {
        'Sales Transactions': '${s.paidTransactions}',
        'Total Sales': _money(s.paidAmount),
      },
      columns: ['Sales Date', 'Transaction Number', 'Invoice No.', 'Amount'],
      count: report.transactions.length,
      row: (index) {
        final t = report.transactions[index];

        return [
          t.transactionDate,
          t.transactionNumber,
          t.invoiceNumber ?? '',
          _money(t.totalAmount),
        ];
      },
      onDownload: () => _download(
        () => SalesReportCsvGenerator.generate(report),
        report.fileName,
      ),
    );
  }

  Widget _buildSoldItems(SoldItemReport report) {
    final s = report.summary;

    return _buildResults(
      summary: {
        'Sold Bales': '${s.soldBales}',
        'Total Sales': _money(s.totalSalesAmount),
      },
      columns: [
        'Sales Date',
        'Transaction Number',
        'Invoice No.',
        'Mat Code',
        'Bale Code',
        'Item Product Name',
        'QTY',
        'SRP',
      ],
      count: report.items.length,
      row: (index) {
        final item = report.items[index];

        return [
          item.transactionDate,
          item.transactionNumber,
          item.invoiceNumber ?? '',
          item.matCode,
          item.baleCode,
          item.description,
          '${item.quantity}',
          _money(item.unitPrice),
        ];
      },
      onDownload: () => _download(
        () => SoldItemReportCsvGenerator.generate(report),
        report.fileName,
      ),
    );
  }

  Widget _buildResults({
    required Map<String, String> summary,
    required List<String> columns,
    required int count,
    required List<String> Function(int) row,
    required VoidCallback onDownload,
  }) {
    final maxPage = count == 0 ? 0 : (count - 1) ~/ _pageSize;
    final page = _page.clamp(0, maxPage).toInt();
    final start = page * _pageSize;
    final end = (start + _pageSize).clamp(0, count).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: summary.entries.map((entry) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${entry.key}: ',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF475569),
                          ),
                        ),
                        TextSpan(
                          text: entry.value,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            FilledButton.icon(
              style: _filledStyle,
              onPressed: count == 0 ? null : onDownload,
              icon: const Icon(Icons.download, size: 16),
              label: const Text('Download CSV'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: count == 0
              ? const Center(child: Text('No records for selected period.'))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                          ),
                          child: DataTable(
                            headingRowHeight: 32,
                            dataRowMinHeight: 30,
                            dataRowMaxHeight: 36,
                            columnSpacing: 12,
                            horizontalMargin: 8,
                            headingTextStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            dataTextStyle: const TextStyle(fontSize: 12),
                            columns: columns.map((label) {
                              return DataColumn(
                                label: Text(label),
                                numeric: const [
                                  'Amount',
                                  'QTY',
                                  'SRP',
                                ].contains(label),
                              );
                            }).toList(),
                            rows: List.generate(end - start, (index) {
                              return DataRow(
                                cells: row(start + index).map((value) {
                                  return DataCell(Text(value));
                                }).toList(),
                              );
                            }),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        const Divider(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                count == 0
                    ? '0 records'
                    : 'Showing ${start + 1}–$end of $count records',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            IconButton(
              tooltip: 'Previous page',
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(4),
              iconSize: 20,
              onPressed: page == 0
                  ? null
                  : () => setState(() => _page = page - 1),
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: 'Next page',
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(4),
              iconSize: 20,
              onPressed: page >= maxPage
                  ? null
                  : () => setState(() => _page = page + 1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}
