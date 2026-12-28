import 'package:material_ui/material_ui.dart';

import '../layouts/navigation_item.dart';

class AppSidebar extends StatelessWidget {
  final List<AppNavigationItem> items;
  final AppNavigationItem selectedItem;
  final ValueChanged<AppNavigationItem> onItemSelected;
  final VoidCallback onLogout;

  const AppSidebar({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onItemSelected,
    required this.onLogout,
  });

  static const _blue = Color(0xFF2563EB);
  static const _textColor = Color(0xFF334155);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
        child: Material(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            padding: const EdgeInsets.all(8),
            children: [
              _buildHeader(),

              const SizedBox(height: 8),

              const Divider(height: 1, color: _border),

              const SizedBox(height: 10),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'MAIN MENU',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
              ),

              const SizedBox(height: 6),

              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _buildMenuRow(
                    icon: item.icon,
                    label: item.label,
                    selected: selectedItem == item,
                    onTap: () => onItemSelected(item),
                  ),
                ),

              const Divider(height: 16, color: _border),

              _buildMenuRow(
                icon: Icons.logout,
                label: 'Logout',
                onTap: onLogout,
                foreground: const Color(0xFFDC2626),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: _blue,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront, color: Colors.white, size: 20),
          ),

          const SizedBox(width: 8),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "GRACIA'S UKAY-UKAY",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),

                SizedBox(height: 2),

                Text(
                  'Management System',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
    Color foreground = _textColor,
  }) {
    final color = selected ? Colors.white : foreground;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? _blue : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: color),

                    const SizedBox(width: 9),

                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
