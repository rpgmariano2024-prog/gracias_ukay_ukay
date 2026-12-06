
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

class PosScreen extends ConsumerWidget {
  const PosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.value;

    if (user == null ||
        !user.isActive ||
        (!user.isAdmin && !user.isOwner)) {
      return const Scaffold(
        body: Center(
          child: Text('Access denied.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.sidebarNavy,
        foregroundColor: Colors.white,
        title: const Text("GRACIA'S UKAY-UKAY"),
        actions: [
          TextButton.icon(
            onPressed: authState.isLoading
                ? null
                : () async {
                    await ref
                        .read(authProvider.notifier)
                        .signOut();
                  },
            icon: const Icon(
              Icons.logout,
              color: Colors.white,
            ),
            label: const Text(
              'LOGOUT',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  size: 64,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(height: 16),
                const Text(
                  'POINT OF SALE',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryText,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Welcome, ${user.fullName}!'),
                const SizedBox(height: 8),
                Text('Account Role: ${user.role}'),
                const SizedBox(height: 8),
                const Text(
                  'Account Status: ACTIVE',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
