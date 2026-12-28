import 'package:material_ui/material_ui.dart';

enum AppNavigationItem {
  dashboard('Dashboard', Icons.dashboard_outlined),
  purchaseOrder('Purchase Order', Icons.assignment_outlined),
  productMaster('Product Master List', Icons.sell_outlined),
  inventory('Inventory', Icons.inventory_2_outlined),
  salesTransaction('Sales Transaction', Icons.shopping_cart_outlined),
  salesHistory('Sales History', Icons.history),
  reports('Reports', Icons.bar_chart_outlined),
  settings('Settings', Icons.settings_outlined),
  brandMaster('Brand Master List', Icons.label_outline);

  const AppNavigationItem(this.label, this.icon);

  final String label;
  final IconData icon;

  static const ownerItems = [
    dashboard,
    purchaseOrder,
    productMaster,
    brandMaster,
    inventory,
    salesHistory,
    reports,
    settings,
  ];

  static const adminItems = [
    purchaseOrder,
    productMaster,
    inventory,
    salesTransaction,
    salesHistory,
    settings,
  ];
}
