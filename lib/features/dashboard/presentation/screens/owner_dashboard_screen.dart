import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/layouts/app_shell.dart';
import '../../../../shared/layouts/navigation_item.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../purchase_order/presentation/screens/purchase_order_screen.dart';
import '../../../product_master/presentation/screens/product_master_screen.dart';
import '../../../brand_master/presentation/screens/brand_master_screen.dart';
import '../../../inventory/presentation/screens/inventory_screen.dart';
import '../../../sales_history/presentation/screens/sales_history_screen.dart';
import '../../../sales_report/presentation/screens/sales_report_screen.dart';
import '../../../business_information/presentation/screens/business_information_screen.dart';

import 'owner_dashboard_content.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  AppNavigationItem _selectedItem = AppNavigationItem.dashboard;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = authState.asData?.value;

    if (user == null || !user.isActive || !user.isOwner) {
      return const Scaffold(
        body: Center(child: Text('Owner dashboard access required.')),
      );
    }

    return AppShell(
      items: AppNavigationItem.ownerItems,
      selectedItem: _selectedItem,
      fullName: user.fullName,
      role: user.role,

      onItemSelected: (item) {
        if (!AppNavigationItem.ownerItems.contains(item)) {
          return;
        }

        setState(() {
          _selectedItem = item;
        });
      },

      onLogout: () async {
        await ref.read(authProvider.notifier).signOut();
      },

      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_selectedItem == AppNavigationItem.dashboard) {
      return const OwnerDashboardContent();
    }

    if (_selectedItem == AppNavigationItem.purchaseOrder) {
      return const PurchaseOrderScreen(isOwner: true);
    }

    if (_selectedItem == AppNavigationItem.productMaster) {
      return const ProductMasterScreen(isOwner: true, canView: true);
    }

    if (_selectedItem == AppNavigationItem.brandMaster) {
      return const BrandMasterScreen();
    }

    if (_selectedItem == AppNavigationItem.inventory) {
      return const InventoryScreen(isOwner: true, canView: true);
    }

    if (_selectedItem == AppNavigationItem.salesHistory) {
      return const SalesHistoryScreen();
    }

    if (_selectedItem == AppNavigationItem.reports) {
      return const SalesReportScreen();
    }

    if (_selectedItem == AppNavigationItem.settings) {
      return const BusinessInformationScreen();
    }

    return const Center(child: Text('Module unavailable.'));
  }
}
