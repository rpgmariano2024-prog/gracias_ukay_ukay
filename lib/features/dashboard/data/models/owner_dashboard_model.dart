import '../../domain/entities/owner_dashboard.dart';

class OwnerDashboardModel extends OwnerDashboard {
  const OwnerDashboardModel({
    required super.manilaDate,
    required super.dateFrom,
    required super.dateTo,
    required super.sales,
    required super.inventory,
    required super.purchaseSummary,
    required super.allTimePurchaseSummary,
    required super.purchaseOrders,
    required super.monthlyPurchaseOrders,
    required super.topProducts,
    required super.trendGrouping,
    required super.salesPurchaseTrend,
  });

  factory OwnerDashboardModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Invalid dashboard response.');
    }

    final sales = _object(json['sales']);
    final inventory = _object(json['inventory']);
    final grouping = json['trend_grouping'];

    if (grouping != 'day' && grouping != 'month' && grouping != 'year') {
      throw const FormatException('Invalid dashboard trend grouping.');
    }

    return OwnerDashboardModel(
      manilaDate: json['manila_date'] as String,
      dateFrom: json['date_from'] as String,
      dateTo: json['date_to'] as String,
      sales: DashboardSales(
        totalSales: _amount(sales['total_sales']),
        totalTransactions: _count(sales['total_transactions']),
        totalBales: _count(sales['total_bales']),
      ),
      inventory: DashboardInventory(
        totalReceived: _count(inventory['total_received']),
        warehouseStock: _count(inventory['warehouse_stock']),
        available: _count(inventory['available']),
        unpriced: _count(inventory['unpriced']),
        unpaid: _count(inventory['unpaid']),
        forRelease: _count(inventory['for_release']),
        releasedToday: _count(inventory['released_today']),
      ),
      purchaseSummary: _purchaseSummary(_object(json['purchase_summary'])),
      allTimePurchaseSummary: _purchaseSummary(
        _object(json['all_time_purchase_summary']),
      ),
      purchaseOrders: _list(json['purchase_orders'], _purchaseOrder),
      monthlyPurchaseOrders: _list(
        json['monthly_purchase_orders'],
        _monthlyPurchase,
      ),
      topProducts: _list(json['top_products'], _topProduct),
      trendGrouping: grouping as String,
      salesPurchaseTrend: _list(json['sales_purchase_trend'], _trendPoint),
    );
  }

  static DashboardPurchaseSummary _purchaseSummary(Map<String, dynamic> json) {
    return DashboardPurchaseSummary(
      totalPo: _count(json['total_po']),
      totalPurchaseCost: _amount(json['total_purchase_cost']),
      missingCostCount: _count(json['missing_cost_count']),
    );
  }

  static DashboardPurchaseOrder _purchaseOrder(Map<String, dynamic> json) {
    final cost = json['total_purchase_cost'];

    return DashboardPurchaseOrder(
      id: json['id'] as String,
      poNumber: json['po_number'] as String,
      orderDate: json['order_date'] as String,
      totalPurchaseCost: cost == null ? null : _amount(cost),
    );
  }

  static DashboardMonthlyPurchase _monthlyPurchase(Map<String, dynamic> json) {
    return DashboardMonthlyPurchase(
      month: json['month'] as String,
      totalPo: _count(json['total_po']),
      totalPurchaseCost: _amount(json['total_purchase_cost']),
      missingCostCount: _count(json['missing_cost_count']),
    );
  }

  static DashboardTopProduct _topProduct(Map<String, dynamic> json) {
    return DashboardTopProduct(
      description: json['description'] as String,
      totalBales: _count(json['total_bales']),
      totalSales: _amount(json['total_sales']),
    );
  }

  static DashboardTrendPoint _trendPoint(Map<String, dynamic> json) {
    return DashboardTrendPoint(
      bucketDate: json['bucket_date'] as String,
      salesAmount: _amount(json['sales_amount']),
      purchaseCost: _amount(json['purchase_cost']),
      totalPo: _count(json['total_po']),
      missingCostCount: _count(json['missing_cost_count']),
    );
  }

  static Map<String, dynamic> _object(dynamic value) {
    if (value is! Map) {
      throw const FormatException('Invalid dashboard object.');
    }

    return Map<String, dynamic>.from(value);
  }

  static List<T> _list<T>(
    dynamic value,
    T Function(Map<String, dynamic>) parser,
  ) {
    if (value is! List) {
      throw const FormatException('Invalid dashboard list.');
    }

    return List<T>.unmodifiable(value.map((item) => parser(_object(item))));
  }

  static int _count(dynamic value) {
    final result = value is num ? value : num.tryParse(value.toString());

    if (result == null ||
        !result.isFinite ||
        result < 0 ||
        result != result.truncate()) {
      throw const FormatException('Invalid dashboard count.');
    }

    return result.toInt();
  }

  static double _amount(dynamic value) {
    final result = value is num
        ? value.toDouble()
        : double.tryParse(value.toString());

    if (result == null || !result.isFinite || result < 0) {
      throw const FormatException('Invalid dashboard amount.');
    }

    return result;
  }
}
