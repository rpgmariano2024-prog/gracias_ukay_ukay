class OwnerDashboard {
  final String manilaDate;
  final String dateFrom;
  final String dateTo;
  final DashboardSales sales;
  final DashboardInventory inventory;
  final DashboardPurchaseSummary purchaseSummary;
  final DashboardPurchaseSummary allTimePurchaseSummary;
  final List<DashboardPurchaseOrder> purchaseOrders;
  final List<DashboardMonthlyPurchase> monthlyPurchaseOrders;
  final List<DashboardTopProduct> topProducts;
  final String trendGrouping;
  final List<DashboardTrendPoint> salesPurchaseTrend;

  const OwnerDashboard({
    required this.manilaDate,
    required this.dateFrom,
    required this.dateTo,
    required this.sales,
    required this.inventory,
    required this.purchaseSummary,
    required this.allTimePurchaseSummary,
    required this.purchaseOrders,
    required this.monthlyPurchaseOrders,
    required this.topProducts,
    required this.trendGrouping,
    required this.salesPurchaseTrend,
  });
}

class DashboardSales {
  final double totalSales;
  final int totalTransactions;
  final int totalBales;

  const DashboardSales({
    required this.totalSales,
    required this.totalTransactions,
    required this.totalBales,
  });
}

class DashboardInventory {
  final int totalReceived;
  final int warehouseStock;
  final int available;
  final int unpriced;
  final int unpaid;
  final int forRelease;
  final int releasedToday;

  const DashboardInventory({
    required this.totalReceived,
    required this.warehouseStock,
    required this.available,
    required this.unpriced,
    required this.unpaid,
    required this.forRelease,
    required this.releasedToday,
  });
}

class DashboardPurchaseSummary {
  final int totalPo;
  final double totalPurchaseCost;
  final int missingCostCount;

  const DashboardPurchaseSummary({
    required this.totalPo,
    required this.totalPurchaseCost,
    required this.missingCostCount,
  });
}

class DashboardPurchaseOrder {
  final String id;
  final String poNumber;
  final String orderDate;
  final double? totalPurchaseCost;

  const DashboardPurchaseOrder({
    required this.id,
    required this.poNumber,
    required this.orderDate,
    required this.totalPurchaseCost,
  });
}

class DashboardMonthlyPurchase {
  final String month;
  final int totalPo;
  final double totalPurchaseCost;
  final int missingCostCount;

  const DashboardMonthlyPurchase({
    required this.month,
    required this.totalPo,
    required this.totalPurchaseCost,
    required this.missingCostCount,
  });
}

class DashboardTopProduct {
  final String description;
  final int totalBales;
  final double totalSales;

  const DashboardTopProduct({
    required this.description,
    required this.totalBales,
    required this.totalSales,
  });
}

class DashboardTrendPoint {
  final String bucketDate;
  final double salesAmount;
  final double purchaseCost;
  final int totalPo;
  final int missingCostCount;

  const DashboardTrendPoint({
    required this.bucketDate,
    required this.salesAmount,
    required this.purchaseCost,
    required this.totalPo,
    required this.missingCostCount,
  });
}
