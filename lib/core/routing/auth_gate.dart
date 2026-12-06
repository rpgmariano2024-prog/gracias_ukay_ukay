
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/presentation/providers/auth_provider.dart';
import '../../features/dashboard/presentation/screens/owner_dashboard_screen.dart';
import '../../features/sales_transaction/presentation/screens/pos_screen.dart';
import '../../screens/login_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.value;

    if (authState.isLoading ||
        authState.hasError ||
        user == null ||
        !user.isActive) {
      return const LoginScreen();
    }

    if (user.isOwner) {
      return const OwnerDashboardScreen();
    }

    if (user.isAdmin) {
      return const PosScreen();
    }

    return const LoginScreen();
  }
}
