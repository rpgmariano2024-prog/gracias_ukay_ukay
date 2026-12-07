import 'package:dio/dio.dart';

import '../../../../core/config/api_client.dart';
import '../models/user_model.dart';

class AuthRemoteDataSource {
  final Dio _dio = ApiClient.dio;

  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
  '/auth/v1/token',
  queryParameters: {
    'grant_type': 'password',
  },
  data: {
    'email': email.trim(),
    'password': password,
  },
);

    final data = response.data;

    if (data == null) {
      throw const FormatException('Invalid authentication response.');
    }

    return data;
  }

  Future<UserModel> getUserProfile({
    required String userId,
    required String accessToken,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      '/rest/v1/profiles',
      queryParameters: {
        'id': 'eq.$userId',
        'select': 'id,full_name,role,is_active',
      },
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );

    final data = response.data;

    if (data == null || data.length != 1) {
      throw const FormatException('Invalid user profile response.');
    }

    return UserModel.fromJson(Map<String, dynamic>.from(data.first as Map));
  }

  Future<UserModel?> revalidateUserProfile({
    required String userId,
    required String accessToken,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      '/rest/v1/profiles',
      queryParameters: {
        'id': 'eq.$userId',
        'select': 'id,full_name,role,is_active',
      },
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Invalid profile validation response.');
    }

    if (data.isEmpty) {
      return null;
    }

    if (data.length != 1) {
      throw const FormatException('Invalid user profile response.');
    }

    return UserModel.fromJson(Map<String, dynamic>.from(data.first as Map));
  }

  Future<Map<String, dynamic>> refreshSession({
    required String refreshToken,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/v1/token',
      queryParameters: {'grant_type': 'refresh_token'},
      data: {'refresh_token': refreshToken},
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Invalid session refresh response.');
    }

    return data;
  }

  Future<void> signOut({required String accessToken}) async {
    await _dio.post(
      '/auth/v1/logout',
      queryParameters: {'scope': 'local'},
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );
  }
}
