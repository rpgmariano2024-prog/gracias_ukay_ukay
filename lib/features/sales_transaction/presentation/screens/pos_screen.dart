import 'package:gracias_ukay_ukay/features/sales_history/presentation/screens/sales_history_screen.dart';
import 'package:gracias_ukay_ukay/features/purchase_order/presentation/screens/purchase_order_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/layouts/app_shell.dart';
import '../../../../shared/layouts/navigation_item.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/providers/permission_provider.dart';
import '../../../product_master/presentation/screens/product_master_screen.dart';
import '../../../inventory/presentation/screens/inventory_screen.dart';
import 'sales_transaction_screen.dart';
import '../../../business_information/presentation/screens/business_information_screen.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  AppNavigationItem _selectedItem = AppNavigationItem.salesTransaction;

  bool _canAccessItem(AppNavigationItem item, Set<String> permissions) {
    if (item == AppNavigationItem.settings) {
      return true;
    }
    if (!AppNavigationItem.adminItems.contains(item)) {
      return false;
    }
    if (item == AppNavigationItem.salesHistory) {
      return permissions.contains('VIEW_SALES_HISTORY');
    }

    if (item == AppNavigationItem.purchaseOrder) {
      return permissions.contains('VIEW_PO');
    }

    if (item == AppNavigationItem.productMaster) {
      return permissions.contains('VIEW_PRODUCT_MASTER');
    }

    if (item == AppNavigationItem.inventory) {
      return permissions.contains('VIEW_INVENTORY');
    }

    if (item == AppNavigationItem.salesTransaction) {
      return permissions.contains('CREATE_TRANSACTION') ||
          permissions.contains('RESUME_TRANSACTION');
    }

    return true;
  }

  void _selectItem(AppNavigationItem item) {
    final user = ref.read(authProvider).asData?.value;

    if (user == null || !user.isAdmin || !user.isActive) {
      return;
    }

    final permissionState = ref.read(permissionProvider);

    final permissions = permissionState.isLoading || permissionState.hasError
        ? <String>{}
        : permissionState.asData?.value ?? <String>{};

    if (!_canAccessItem(item, permissions)) {
      return;
    }

    setState(() {
      _selectedItem = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.asData?.value;

    final permissionState = ref.watch(permissionProvider);

    if (user == null || !user.isAdmin || !user.isActive) {
      return const Scaffold(body: Center(child: Text('Access denied.')));
    }

    final permissions = permissionState.isLoading || permissionState.hasError
        ? <String>{}
        : permissionState.asData?.value ?? <String>{};

    final canViewPO = permissions.contains('VIEW_PO');

    final canReceiveBales = canViewPO && permissions.contains('RECEIVE_BALES');

    final canViewProductMaster = permissions.contains('VIEW_PRODUCT_MASTER');

    final canViewInventory = permissions.contains('VIEW_INVENTORY');

    final canCreateTransaction = permissions.contains('CREATE_TRANSACTION');

    final canResumeTransaction = permissions.contains('RESUME_TRANSACTION');

    final canRecordPayment = permissions.contains('RECORD_PAYMENT');

    final canConfirmRelease = permissions.contains('CONFIRM_RELEASE');

    final visibleItems = AppNavigationItem.adminItems.where((item) {
      return _canAccessItem(item, permissions);
    }).toList();

    final activeItem = visibleItems.contains(_selectedItem)
        ? _selectedItem
        : visibleItems.isNotEmpty
        ? visibleItems.first
        : _selectedItem;

    Widget content;

    if (permissionState.isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (permissionState.hasError) {
      content = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to load permissions.'),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                ref.invalidate(permissionProvider);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    } else if (!_canAccessItem(activeItem, permissions)) {
      content = const Center(child: Text('Access denied.'));
    } else if (activeItem == AppNavigationItem.purchaseOrder) {
      content = PurchaseOrderScreen(
        isOwner: false,
        canView: canViewPO,
        canReceive: canReceiveBales,
      );
    } else if (activeItem == AppNavigationItem.productMaster) {
      content = ProductMasterScreen(
        isOwner: false,
        canView: canViewProductMaster,
      );
    } else if (activeItem == AppNavigationItem.inventory) {
      content = InventoryScreen(isOwner: false, canView: canViewInventory);
    } else if (activeItem == AppNavigationItem.salesTransaction) {
      content = SalesTransactionScreen(
        canCreateTransaction: canCreateTransaction,
        canResumeTransaction: canResumeTransaction,
        canRecordPayment: canRecordPayment,
        canConfirmRelease: canConfirmRelease,
      );
    } else {
      content = _buildContent(activeItem);
    }

    return AppShell(
      items: visibleItems,
      selectedItem: activeItem,
      fullName: user.fullName,
      role: user.role,
      onItemSelected: _selectItem,
      onLogout: () async {
        await ref.read(authProvider.notifier).signOut();
      },
      child: content,
    );
  }

  Widget _buildContent(AppNavigationItem item) {
    if (item == AppNavigationItem.settings) {
      return const BusinessInformationScreen();
    }
    if (item == AppNavigationItem.salesHistory) {
      return const SalesHistoryScreen();
    }
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: 56, color: const Color(0xFF2563EB)),
              const SizedBox(height: 16),
              Text(
                item.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Module under development.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
