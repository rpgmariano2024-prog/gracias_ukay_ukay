import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../product_master/presentation/screens/product_master_screen.dart';
import '../../../inventory/presentation/screens/inventory_screen.dart';
import '../../../purchase_order/presentation/screens/purchase_order_screen.dart';
import '../../../../shared/layouts/app_shell.dart';
import '../../../../shared/layouts/navigation_item.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  AppNavigationItem _selectedItem = AppNavigationItem.dashboard;

  void _selectItem(AppNavigationItem item) {
    if (!AppNavigationItem.ownerItems.contains(item)) {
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

    if (user == null || !user.isOwner || !user.isActive) {
      return const Scaffold(body: Center(child: Text('Access denied.')));
    }

    return AppShell(
      items: AppNavigationItem.ownerItems,
      selectedItem: _selectedItem,
      fullName: user.fullName,
      role: user.role,
      onItemSelected: _selectItem,
      onLogout: () async {
        await ref.read(authProvider.notifier).signOut();
      },
      child: _selectedItem == AppNavigationItem.purchaseOrder
          ? const PurchaseOrderScreen(isOwner: true)
          : _selectedItem == AppNavigationItem.productMaster
          ? const ProductMasterScreen(isOwner: true, canView: true)
          : _selectedItem == AppNavigationItem.inventory
          ? const InventoryScreen(isOwner: true, canView: true)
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
