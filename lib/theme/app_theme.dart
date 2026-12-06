import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color primaryBlue = Color(0xFF2563EB);
  static const Color sidebarNavy = Color(0xFF0F172A);
  static const Color background = Color(0xFFF1F5F9);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color primaryText = Color(0xFF1E293B);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFDC2626);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryBlue,
    ),
    scaffoldBackgroundColor: background,
  );
}