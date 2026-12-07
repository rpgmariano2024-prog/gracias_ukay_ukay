import 'package:material_ui/material_ui.dart';

import '../layouts/navigation_item.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onItemSelected,
    required this.onLogout,
  });

  final List<AppNavigationItem> items;
  final AppNavigationItem selectedItem;
  final ValueChanged<AppNavigationItem> onItemSelected;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE6FFFFFF), Color(0x66FFFFFF)],
        ),
        border: Border.all(color: const Color(0xCCFFFFFF), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100F172A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: Color(0xFF2563EB),
                  child: Icon(Icons.storefront_outlined, color: Colors.white),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "GRACIA'S UKAY-UKAY",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Management System',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFFCBD5E1)),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 16, 12, 12),
            child: Text(
              'MAIN MENU',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
                color: Color(0xFF475569),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [for (final item in items) _buildNavigationItem(item)],
            ),
          ),
          const Divider(color: Color(0xFFCBD5E1)),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onLogout,
              hoverColor: const Color(0x15DC2626),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20, color: Color(0xFFB91C1C)),
                    SizedBox(width: 12),
                    Text(
                      'Logout',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          const Divider(color: Color(0xFFE2E8F0)),

          const SizedBox(height: 8),

          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Developed by',
                style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
              SizedBox(height: 4),
              Text(
                'RPG',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                  color: Color(0xFF1E293B),
                ),
              ),
              SizedBox(height: 4),
              Text(
                '© 2026 RPG. All Rights Reserved.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 9, color: Color(0xFF64748B)),
              ),
              SizedBox(height: 4),
              Text(
                'Version 1.0.0',
                style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationItem(AppNavigationItem item) {
    final isSelected = item == selectedItem;

    final foregroundColor = isSelected ? Colors.white : const Color(0xFF334155);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isSelected ? const Color(0xFF2563EB) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: isSelected
              ? const Color(0x20FFFFFF)
              : const Color(0x152563EB),
          onTap: () => onItemSelected(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(item.icon, size: 21, color: foregroundColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: foregroundColor,
                    ),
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
