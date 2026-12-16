import 'package:gracias_ukay_ukay/features/purchase_order/presentation/screens/purchase_order_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/layouts/app_shell.dart';
import '../../../../shared/layouts/navigation_item.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

import 'package:gracias_ukay_ukay/features/authentication/presentation/providers/permission_provider.dart';

import '../../../product_master/presentation/screens/product_master_screen.dart';
import '../../../inventory/presentation/screens/inventory_screen.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  AppNavigationItem _selectedItem = AppNavigationItem.salesTransaction;

  void _selectItem(AppNavigationItem item) {
    if (!AppNavigationItem.adminItems.contains(item)) {
      return;
    }

    if (item == AppNavigationItem.productMaster) {
      if (item == AppNavigationItem.inventory) {
        final permissionState = ref.read(permissionProvider);

        if (permissionState.isLoading ||
            permissionState.hasError ||
            !(permissionState.asData?.value.contains('VIEW_INVENTORY') ??
                false)) {
          return;
        }
      }
      final permissionState = ref.read(permissionProvider);

      if (permissionState.isLoading ||
          permissionState.hasError ||
          !(permissionState.asData?.value.contains('VIEW_PRODUCT_MASTER') ??
              false)) {
        return;
      }
    }
    if (item == AppNavigationItem.purchaseOrder) {
      final permissionState = ref.read(permissionProvider);

      if (permissionState.isLoading ||
          permissionState.hasError ||
          !(permissionState.asData?.value.contains('VIEW_PO') ?? false)) {
        return;
      }
    }

    setState(() {
      _selectedItem = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    final permissionState = ref.watch(permissionProvider);

    final permissions = permissionState.isLoading || permissionState.hasError
        ? <String>{}
        : permissionState.asData?.value ?? <String>{};

    final canViewPO = permissions.contains('VIEW_PO');
    final canViewProductMaster = permissions.contains('VIEW_PRODUCT_MASTER');
    final canViewInventory = permissions.contains('VIEW_INVENTORY');

    final canReceiveBales = canViewPO && permissions.contains('RECEIVE_BALES');
    final authState = ref.watch(authProvider);
    final user = authState.asData?.value;

    if (user == null || !user.isAdmin || !user.isActive) {
      return const Scaffold(body: Center(child: Text('Access denied.')));
    }

    return AppShell(
      items: AppNavigationItem.adminItems.where((item) {
        if (item == AppNavigationItem.purchaseOrder) {
          return canViewPO;
        }

        if (item == AppNavigationItem.productMaster) {
          return canViewProductMaster;
        }
        if (item == AppNavigationItem.inventory) {
          return canViewInventory;
        }
        return true;
      }).toList(),
      selectedItem: _selectedItem,
      fullName: user.fullName,
      role: user.role,
      onItemSelected: _selectItem,
      onLogout: () async {
        await ref.read(authProvider.notifier).signOut();
      },
      child: _selectedItem == AppNavigationItem.purchaseOrder
          ? PurchaseOrderScreen(
              isOwner: false,
              canView: canViewPO,
              canReceive: canReceiveBales,
            )
          : _selectedItem == AppNavigationItem.productMaster
          ? ProductMasterScreen(isOwner: false, canView: canViewProductMaster)
          : _selectedItem == AppNavigationItem.inventory
          ? InventoryScreen(isOwner: false, canView: canViewInventory)
          : _buildContent(),
    );
  }

  Widget _buildContent() {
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
              Icon(
                _selectedItem.icon,
                size: 56,
                color: const Color(0xFF2563EB),
              ),
              const SizedBox(height: 16),
              Text(
                _selectedItem.label,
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
