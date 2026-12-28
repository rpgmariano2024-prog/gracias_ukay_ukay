import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gracias_ukay_ukay/core/config/api_client.dart';
import 'package:gracias_ukay_ukay/core/storage/session_manager.dart';
import 'package:gracias_ukay_ukay/core/storage/session_refresh_service.dart';
import 'package:gracias_ukay_ukay/features/authentication/data/datasources/auth_remote_datasource.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final email = Platform.environment['TEST_EMAIL'];
  final password = Platform.environment['TEST_PASSWORD'];

  test(
    'Actual Supabase session refresh',
    () async {
      await dotenv.load(fileName: '.env');

      final remoteDataSource = AuthRemoteDataSource();
      final sessionManager = SessionManager();

      final refreshService = SessionRefreshService(
        sessionManager,
        (token) => remoteDataSource.refreshSession(
          refreshToken: token,
        ),
      );

      ApiClient.configureSession(refreshService);

      try {
        final response = await remoteDataSource.signIn(
          email: email!,
          password: password!,
        );

        final accessToken =
            response['access_token'] as String;

        final refreshToken =
            response['refresh_token'] as String;

        final userData =
            response['user'] as Map<String, dynamic>;

        final userId = userData['id'] as String;

        sessionManager.saveSession(
          accessToken: accessToken,
          refreshToken: refreshToken,
          expiresIn: 0,
        );

        final profileResponse = await ApiClient.dio.get(
          '/rest/v1/profiles',
          queryParameters: {
            'id': 'eq.$userId',
            'select': 'id,full_name,role,is_active',
          },
        );

        expect(profileResponse.statusCode, 200);
        expect(profileResponse.data, isA<List>());
        expect(profileResponse.data, hasLength(1));

        expect(sessionManager.hasSession, isTrue);
        expect(
          sessionManager.isAccessTokenExpired,
          isFalse,
        );

        expect(
          sessionManager.refreshToken,
          isNot(refreshToken),
        );
      } finally {
        final token = sessionManager.accessToken;

        try {
          if (token != null) {
            await remoteDataSource.signOut(
              accessToken: token,
            );
          }
        } finally {
          sessionManager.clearSession();
        }
      }

      expect(sessionManager.hasSession, isFalse);
    },
    skip: email == null || password == null
        ? 'Test credentials are not configured.'
        : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}