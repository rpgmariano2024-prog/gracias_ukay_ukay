import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/owner_dashboard.dart';
import '../../domain/entities/owner_dashboard_query.dart';
import '../providers/owner_dashboard_provider.dart';

const _blue = Color(0xFF2563EB);
const _green = Color(0xFF15803D);
const _orange = Color(0xFFD97706);
const _purple = Color(0xFF7C3AED);
const _red = Color(0xFFDC2626);
const _navy = Color(0xFF0F172A);
const _muted = Color(0xFF64748B);
const _border = Color(0xFFE2E8F0);
const _pale = Color(0xFFEFF6FF);

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

enum _Period { today, monthly, yearly, custom }

class OwnerDashboardContent extends ConsumerStatefulWidget {
  const OwnerDashboardContent({super.key});

  @override
  ConsumerState<OwnerDashboardContent> createState() =>
      _OwnerDashboardContentState();
}

class _OwnerDashboardContentState extends ConsumerState<OwnerDashboardContent> {
  _Period _period = _Period.today;
  late DateTime _today;
  late OwnerDashboardQuery _query;

  final _menu = MenuController();
  Timer? _timer;
  int _calendarVersion = 0;

  @override
  void initState() {
    super.initState();

    _today = OwnerDashboardQuery.manilaToday();
    _query = _preset();

    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && OwnerDashboardQuery.manilaToday() != _today) {
        _refresh();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  OwnerDashboardQuery _preset() {
    final from = switch (_period) {
      _Period.monthly => DateTime.utc(_today.year, _today.month),
      _Period.yearly => DateTime.utc(_today.year),
      _ => _today,
    };

    return OwnerDashboardQuery(dateFrom: from, dateTo: _today);
  }

  void _refresh() {
    setState(() {
      _today = OwnerDashboardQuery.manilaToday();

      if (_period != _Period.custom) {
        _query = _preset();
      }
    });

    ref.invalidate(ownerDashboardProvider(_query));
  }

  void _select(_Period period) {
    setState(() {
      _period = period;
      _today = OwnerDashboardQuery.manilaToday();
      _query = _preset();
    });

    ref.invalidate(ownerDashboardProvider(_query));
  }

  void _apply(DateTime from, DateTime to) {
    _menu.close();

    setState(() {
      _period = _Period.custom;
      _query = OwnerDashboardQuery(dateFrom: from, dateTo: to);
    });

    ref.invalidate(ownerDashboardProvider(_query));
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(ownerDashboardProvider(_query));

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _toolbar(),
          const SizedBox(height: 8),
          result.when(
            skipLoadingOnRefresh: false,
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => _panel(
              'Dashboard unavailable',
              Row(
                children: [
                  const Expanded(child: Text('Unable to load dashboard.')),
                  OutlinedButton(
                    onPressed: _refresh,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: _dashboard,
          ),
        ],
      ),
    );
  }

  // ==================================================
  // DATE FILTER
  // ==================================================

  Widget _toolbar() => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _periodButton(_Period.today, 'Today'),
          _periodButton(_Period.monthly, 'Monthly'),
          _periodButton(_Period.yearly, 'Yearly'),

          MenuAnchor(
            controller: _menu,
            alignmentOffset: const Offset(0, 4),
            menuChildren: [
              _RangeCalendar(
                key: ValueKey(_calendarVersion),
                from: _query.dateFrom,
                to: _query.dateTo,
                today: _today,
                onApply: _apply,
                onCancel: _menu.close,
              ),
            ],
            builder: (context, controller, child) => OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: _period == _Period.custom
                    ? _blue
                    : Colors.white,
                foregroundColor: _period == _Period.custom
                    ? Colors.white
                    : _navy,
              ),
              onPressed: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  setState(() {
                    _today = OwnerDashboardQuery.manilaToday();

                    _calendarVersion++;
                  });

                  controller.open();
                }
              },
              icon: const Icon(Icons.calendar_month, size: 16),
              label: const Text('Custom'),
            ),
          ),
        ],
      ),

      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_query.dateFromParam} – '
            '${_query.dateToParam}',
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, size: 20, color: _blue),
          ),
        ],
      ),
    ],
  );

  Widget _periodButton(_Period period, String label) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      backgroundColor: _period == period ? _blue : Colors.white,
      foregroundColor: _period == period ? Colors.white : _navy,
    ),
    onPressed: () => _select(period),
    child: Text(label),
  );

  // ==================================================
  // DASHBOARD CONTENT
  // ==================================================

  Widget _dashboard(OwnerDashboard d) {
    final i = d.inventory;
    final p = d.purchaseSummary;
    final all = d.allTimePurchaseSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tiles([
          _metric('Total Sales', _money(d.sales.totalSales), _green),
          _metric('Transactions', '${d.sales.totalTransactions}', _navy),
          _metric('Sold Bales', '${d.sales.totalBales}', _green),
          _metric('Purchase Orders', '${p.totalPo}', _purple),
          _metric('Purchase Cost', _money(p.totalPurchaseCost), _blue),
        ], 150),

        const SizedBox(height: 8),

        _heading('Current Inventory · ${d.manilaDate} (PH)'),

        _tiles([
          _metric('Total Received', '${i.totalReceived}', _navy),
          _metric('Warehouse Stock', '${i.warehouseStock}', _blue),
          _metric('Available Stock', '${i.available}', _green),
          _metric('Unpriced', '${i.unpriced}', _orange),
          _metric('Unpaid', '${i.unpaid}', _red),
          _metric('For Release', '${i.forRelease}', _purple),
          _metric('Released Today', '${i.releasedToday}', _green),
        ], 115),

        const SizedBox(height: 8),

        _panel(
          'Sales vs Purchase Cost',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  _legend('Sales', _green),
                  _legend('Purchase Cost', _blue),
                ],
              ),

              if (p.missingCostCount > 0)
                Text(
                  '${p.missingCostCount} PO(s) '
                  'have missing costs. '
                  'Only recorded costs are shown.',
                  style: const TextStyle(fontSize: 11, color: _orange),
                ),

              const SizedBox(height: 8),

              _Chart(
                points: [
                  for (final point in d.salesPurchaseTrend)
                    _Point(
                      _bucketLabel(point.bucketDate, d.trendGrouping),
                      point.salesAmount,
                      comparison: point.purchaseCost,
                    ),
                ],
                color: _green,
                comparisonColor: _blue,
                money: true,
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        _tiles([
          _panel(
            'Purchase Cost per PO',
            _Chart(
              points: [
                for (final po in d.purchaseOrders)
                  _Point(po.poNumber, po.totalPurchaseCost),
              ],
              color: _blue,
              money: true,
            ),
            detail: '${p.totalPo} PO · Selected period',
          ),

          _panel(
            'All-time Purchase Cost',
            _Chart(
              points: [
                for (final m in d.monthlyPurchaseOrders)
                  _Point(_bucketLabel(m.month, 'month'), m.totalPurchaseCost),
              ],
              color: _purple,
              money: true,
            ),
            detail:
                '${_money(all.totalPurchaseCost)}'
                '${all.missingCostCount > 0 ? ' · Incomplete costs' : ''}',
          ),

          _panel(
            'All-time PO Count',
            _Chart(
              points: [
                for (final m in d.monthlyPurchaseOrders)
                  _Point(_bucketLabel(m.month, 'month'), m.totalPo.toDouble()),
              ],
              color: _blue,
              money: false,
            ),
            detail: '${all.totalPo} PO',
          ),
        ], 290),

        const SizedBox(height: 8),

        _tiles([
          _panel('Warehouse Stock by Status', _StockChart(i)),
          _panel(
            'Top 10 Best-Selling Products',
            _topProducts(d.topProducts),
            detail: 'Selected period · by quantity sold',
          ),
        ], 390),
      ],
    );
  }

  // ==================================================
  // TOP 10 PRODUCTS
  // ==================================================

  Widget _topProducts(List<DashboardTopProduct> items) {
    if (items.isEmpty) {
      return const Text(
        'No completed sales in this period.',
        style: TextStyle(fontSize: 12, color: _muted),
      );
    }

    return Column(
      children: [
        const Row(
          children: [
            SizedBox(width: 24, child: Text('#')),
            Expanded(child: Text('Description')),
            SizedBox(width: 42, child: Text('Qty', textAlign: TextAlign.right)),
            SizedBox(
              width: 104,
              child: Text('Sales', textAlign: TextAlign.right),
            ),
          ],
        ),

        const Divider(height: 8),

        for (var index = 0; index < items.length && index < 10; index++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(width: 24, child: Text('${index + 1}')),
                Expanded(
                  child: Tooltip(
                    message: items[index].description,
                    child: Text(
                      items[index].description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                SizedBox(
                  width: 42,
                  child: Text(
                    '${items[index].totalBales}',
                    textAlign: TextAlign.right,
                  ),
                ),
                SizedBox(
                  width: 104,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(_money(items[index].totalSales)),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 4),
        ],
      ],
    );
  }
}

// ==================================================
// FORMATTERS
// ==================================================

String _money(double value) {
  final parts = value.toStringAsFixed(2).split('.');

  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );

  return '₱$whole.${parts.last}';
}

String _short(double value, bool money) {
  final prefix = money ? '₱' : '';

  if (value >= 1000000) {
    return '$prefix'
        '${(value / 1000000).toStringAsFixed(1)}M';
  }

  if (value >= 1000) {
    return '$prefix'
        '${(value / 1000).toStringAsFixed(1)}K';
  }

  return '$prefix${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1)}';
}

String _bucketLabel(String value, String grouping) {
  final date = DateTime.parse(value);
  final month = _months[date.month - 1];

  return switch (grouping) {
    'year' => '${date.year}',
    'month' => '$month ${date.year}',
    _ => '$month ${date.day}',
  };
}

// ==================================================
// COMPACT UI COMPONENTS
// ==================================================

Widget _heading(String title) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: Text(
    title,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: _navy,
    ),
  ),
);

Widget _tiles(List<Widget> items, double minWidth) => LayoutBuilder(
  builder: (context, c) {
    const gap = 8.0;

    final count = math.max(
      1,
      math.min(items.length, ((c.maxWidth + gap) / (minWidth + gap)).floor()),
    );

    final width = (c.maxWidth - gap * (count - 1)) / count;

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [for (final item in items) SizedBox(width: width, child: item)],
    );
  },
);

Widget _panel(String title, Widget child, {String? detail}) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(title),
      if (detail != null)
        Text(detail, style: const TextStyle(fontSize: 11, color: _muted)),
      const SizedBox(height: 6),
      child,
    ],
  ),
);

Widget _metric(String label, String value, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
  decoration: BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, color: _muted),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    ],
  ),
);

Widget _legend(String label, Color color) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Container(width: 10, height: 10, color: color),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(fontSize: 11)),
  ],
);

// ==================================================
// COMPACT DATE RANGE CALENDAR
// ==================================================

class _RangeCalendar extends StatefulWidget {
  final DateTime from;
  final DateTime to;
  final DateTime today;

  final void Function(DateTime, DateTime) onApply;
  final VoidCallback onCancel;

  const _RangeCalendar({
    super.key,
    required this.from,
    required this.to,
    required this.today,
    required this.onApply,
    required this.onCancel,
  });

  @override
  State<_RangeCalendar> createState() => _RangeCalendarState();
}

class _RangeCalendarState extends State<_RangeCalendar> {
  late DateTime _start = widget.from;
  late DateTime _end = widget.to;

  late DateTime _shown = DateTime.utc(_end.year, _end.month);

  bool _pickEnd = false;

  void _move(int months) {
    setState(() {
      _shown = DateTime.utc(_shown.year, _shown.month + months);
    });
  }

  void _choose(DateTime date) {
    setState(() {
      if (!_pickEnd) {
        _start = date;
        _end = date;
        _pickEnd = true;
      } else {
        if (date.isBefore(_start)) {
          _end = _start;
          _start = date;
        } else {
          _end = date;
        }

        _pickEnd = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final offset = _shown.weekday % 7;

    final days = DateTime.utc(_shown.year, _shown.month + 1, 0).day;

    final last = DateTime.utc(widget.today.year, widget.today.month);

    return SizedBox(
      width: 310,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _pickEnd ? 'Select end date' : 'Select start date',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _arrow(
                  Icons.first_page,
                  'Previous year',
                  -12,
                  _shown.year > 2000,
                ),
                _arrow(
                  Icons.chevron_left,
                  'Previous month',
                  -1,
                  _shown.year > 2000 || _shown.month > 1,
                ),
                Text(
                  '${_months[_shown.month - 1]} '
                  '${_shown.year}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                _arrow(
                  Icons.chevron_right,
                  'Next month',
                  1,
                  _shown.isBefore(last),
                ),
                _arrow(
                  Icons.last_page,
                  'Next year',
                  12,
                  !DateTime.utc(_shown.year + 1, _shown.month).isAfter(last),
                ),
              ],
            ),

            Row(
              children: [
                for (final day in ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'])
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: _muted),
                    ),
                  ),
              ],
            ),

            for (var week = 0; week < (offset + days + 6) ~/ 7; week++)
              Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(child: _day(week * 7 + col - offset + 1, days)),
                ],
              ),

            const Divider(height: 10),

            Text(
              '${OwnerDashboardQuery.formatDate(_start)}'
              ' – '
              '${OwnerDashboardQuery.formatDate(_end)}',
              style: const TextStyle(fontSize: 12),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: widget.onCancel,
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () {
                    widget.onApply(_start, _end);
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _arrow(IconData icon, String tooltip, int delta, bool enabled) =>
      IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        onPressed: enabled ? () => _move(delta) : null,
        icon: Icon(icon, size: 18),
      );

  Widget _day(int day, int days) {
    if (day < 1 || day > days) {
      return const SizedBox(height: 32);
    }

    final date = DateTime.utc(_shown.year, _shown.month, day);

    final disabled = date.isAfter(widget.today);
    final edge = date == _start || date == _end;

    final selected = !date.isBefore(_start) && !date.isAfter(_end);

    return Padding(
      padding: const EdgeInsets.all(1),
      child: Material(
        color: edge
            ? _blue
            : selected
            ? _pale
            : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          onTap: disabled ? null : () => _choose(date),
          child: SizedBox(
            height: 30,
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 12,
                  color: disabled
                      ? const Color(0xFFCBD5E1)
                      : edge
                      ? Colors.white
                      : _navy,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// BAR CHART DATA
// ==================================================

class _Point {
  final String label;
  final double? value;
  final double? comparison;

  const _Point(this.label, this.value, {this.comparison});
}

// ==================================================
// SALES AND PURCHASE COST BAR CHART
// ==================================================

class _Chart extends StatelessWidget {
  final List<_Point> points;
  final Color color;
  final Color? comparisonColor;
  final bool money;

  const _Chart({
    required this.points,
    required this.color,
    required this.money,
    this.comparisonColor,
  });

  double _maximum() {
    final largest = points.fold<double>(
      0,
      (a, p) => math.max(a, math.max(p.value ?? 0.0, p.comparison ?? 0.0)),
    );

    if (largest == 0) return 4;

    if (!money) {
      return (math.max(1, (largest / 4).ceil()) * 4).toDouble();
    }

    final raw = largest / 4;

    final step = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();

    return ((raw / step).ceil() * step * 4).toDouble();
  }

  String _full(double? value) {
    if (value == null) return 'Not set';

    return money ? _money(value) : value.toInt().toString();
  }

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 170,
        child: Center(
          child: Text(
            'No records in this period.',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
        ),
      );
    }

    const height = 132.0;
    final max = _maximum();

    final grouped = comparisonColor != null;

    return SizedBox(
      height: 188,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: money ? 54 : 32,
            height: height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var n = 4; n >= 0; n--)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      _short(max * n / 4, money),
                      style: const TextStyle(fontSize: 10, color: _muted),
                    ),
                  ),
              ],
            ),
          ),

          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final width = math.max(
                  c.maxWidth,
                  points.length * (grouped ? 72.0 : 94.0),
                );

                final cell = width / points.length;

                final barWidth = math.min(
                  grouped ? 25.0 : 42.0,
                  cell * (grouped ? .32 : .55),
                );

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      children: [
                        SizedBox(
                          height: height,
                          child: Stack(
                            children: [
                              for (var n = 0; n <= 4; n++)
                                Positioned(
                                  top: math.min(height - 1, height * n / 4),
                                  left: 0,
                                  right: 0,
                                  child: Container(height: 1, color: _border),
                                ),

                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final p in points)
                                    SizedBox(
                                      width: cell,
                                      height: height,
                                      child: Tooltip(
                                        message: grouped
                                            ? '${p.label}\n'
                                                  'Sales: ${_full(p.value)}\n'
                                                  'Purchase Cost: '
                                                  '${_full(p.comparison)}'
                                            : '${p.label}: '
                                                  '${_full(p.value)}',
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            _bar(
                                              p.value,
                                              max,
                                              height,
                                              barWidth,
                                              color,
                                            ),
                                            if (grouped) ...[
                                              const SizedBox(width: 4),
                                              _bar(
                                                p.comparison,
                                                max,
                                                height,
                                                barWidth,
                                                comparisonColor!,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 4),

                        Row(
                          children: [
                            for (final p in points)
                              SizedBox(
                                width: cell,
                                child: Column(
                                  children: [
                                    Text(
                                      p.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: _muted,
                                      ),
                                    ),
                                    _valueLabel(p.value, color),
                                    if (grouped)
                                      _valueLabel(
                                        p.comparison,
                                        comparisonColor!,
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _valueLabel(double? value, Color color) => Text(
    value == null ? 'Not set' : _short(value, money),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
  );

  Widget _bar(
    double? value,
    double max,
    double height,
    double width,
    Color color,
  ) => Container(
    width: width,
    height: height * ((value ?? 0) / max).clamp(0.0, 1.0).toDouble(),
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
    ),
  );
}

// ==================================================
// INVENTORY DOUGHNUT CHART
// ==================================================

class _StockChart extends StatelessWidget {
  final DashboardInventory inventory;

  const _StockChart(this.inventory);

  @override
  Widget build(BuildContext context) {
    final values = [
      inventory.available,
      inventory.unpriced,
      inventory.unpaid,
      inventory.forRelease,
    ];

    const labels = ['Available', 'Unpriced', 'Unpaid', 'For Release'];

    final total = values.fold<int>(0, (a, b) => a + b);

    return Wrap(
      alignment: WrapAlignment.spaceAround,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 126,
          height: 126,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(126, 126),
                painter: _StockPainter(values),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                  const Text(
                    'Bales',
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                ],
              ),
            ],
          ),
        ),

        SizedBox(
          width: 140,
          child: Column(
            children: [
              for (var i = 0; i < values.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      _legend(labels[i], _stockColors[i]),
                      const Spacer(),
                      Text(
                        '${values[i]}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

const _stockColors = [_green, _orange, _red, _purple];

class _StockPainter extends CustomPainter {
  final List<int> values;

  const _StockPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.shortestSide / 2 - 12,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..color = _border;

    canvas.drawArc(rect, 0, 2 * math.pi, false, paint);

    final total = values.fold<int>(0, (a, b) => a + b);

    if (total == 0) return;

    var angle = -math.pi / 2;

    for (var i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * values[i] / total;

      paint.color = _stockColors[i];

      canvas.drawArc(rect, angle, sweep, false, paint);

      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _StockPainter oldDelegate) {
    if (oldDelegate.values.length != values.length) {
      return true;
    }

    for (var i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i]) {
        return true;
      }
    }

    return false;
  }
}
