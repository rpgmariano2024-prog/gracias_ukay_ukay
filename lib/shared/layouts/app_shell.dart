import 'package:material_ui/material_ui.dart';

import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import 'navigation_item.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.fullName,
    required this.role,
    required this.onItemSelected,
    required this.onLogout,
    required this.child,
  });

  final List<AppNavigationItem> items;
  final AppNavigationItem selectedItem;
  final String fullName;
  final String role;
  final ValueChanged<AppNavigationItem> onItemSelected;
  final VoidCallback onLogout;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFB8CDE9), Color(0xFFE0EAF8), Color(0xFFF1F5F9)],
          ),
        ),
        child: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSidebar(
                items: items,
                selectedItem: selectedItem,
                onItemSelected: onItemSelected,
                onLogout: onLogout,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppHeader(
                        title: selectedItem.label,
                        fullName: fullName,
                        role: role,
                      ),
                      const SizedBox(height: 16),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
