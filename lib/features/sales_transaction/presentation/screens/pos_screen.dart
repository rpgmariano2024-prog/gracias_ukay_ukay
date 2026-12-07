import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/layouts/app_shell.dart';
import '../../../../shared/layouts/navigation_item.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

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

    setState(() {
      _selectedItem = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.asData?.value;

    if (user == null || !user.isAdmin || !user.isActive) {
      return const Scaffold(body: Center(child: Text('Access denied.')));
    }

    return AppShell(
      items: AppNavigationItem.adminItems,
      selectedItem: _selectedItem,
      fullName: user.fullName,
      role: user.role,
      onItemSelected: _selectItem,
      onLogout: () async {
        await ref.read(authProvider.notifier).signOut();
      },
      child: _buildContent(),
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
