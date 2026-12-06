import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  ApiConfig._();

  static String get baseUrl =>
      dotenv.get('SUPABASE_URL');

  static String get publishableKey =>
      dotenv.get('SUPABASE_PUBLISHABLE_KEY');

  static String get restUrl => '$baseUrl/rest/v1';

  static String get authUrl => '$baseUrl/auth/v1';
}