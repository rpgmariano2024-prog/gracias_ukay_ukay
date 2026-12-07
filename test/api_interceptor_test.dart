
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gracias_ukay_ukay/core/config/api_interceptor.dart';
import 'package:gracias_ukay_ukay/core/errors/api_exception.dart';
import 'package:gracias_ukay_ukay/core/storage/session_manager.dart';
import 'package:gracias_ukay_ukay/core/storage/session_refresh_service.dart';

// ============================================================
// MOCK HTTP ADAPTER
// ============================================================

class MockHttpAdapter implements HttpClientAdapter {
  int requestCount = 0;

  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;

    lastRequest = options;

    return ResponseBody.fromString(
      '{"success":true}',
      200,
      headers: {
        Headers.contentTypeHeader: [
          Headers.jsonContentType,
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

// ============================================================
// TEST API CLIENT
// ============================================================

Dio createTestClient(
  MockHttpAdapter adapter, {
  SessionRefreshService? refreshService,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test',
      headers: {
        'apikey': 'dummy-test-key',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.httpClientAdapter = adapter;

  dio.interceptors.add(
    ApiInterceptor(
      sessionRefreshService: refreshService,
    ),
  );

  return dio;
}

// ============================================================
// ERROR MATCHER
// ============================================================

Matcher apiErrorMatcher(String message) {
  return isA<DioException>().having(
    (error) => error.error,
    'error',
    isA<ApiException>().having(
      (error) => error.message,
      'message',
      message,
    ),
  );
}

// ============================================================
// API SECURITY TESTS
// ============================================================

void main() {
  setUp(() {
    dotenv.loadFromString(
      envString: '''
SUPABASE_URL=https://example.test
SUPABASE_PUBLISHABLE_KEY=dummy-test-key
''',
    );
  });

  group('API Interceptor Security', () {
    // ========================================================
    // TEST 1 - EXTERNAL ORIGIN PROTECTION
    // ========================================================

    test('External API origin is blocked', () async {
      final adapter = MockHttpAdapter();
      final dio = createTestClient(adapter);

      addTearDown(() => dio.close(force: true));

      await expectLater(
        dio.get('https://external.test/rest/v1/profiles'),
        throwsA(
          apiErrorMatcher('Untrusted API destination.'),
        ),
      );

      expect(adapter.requestCount, 0);
      expect(adapter.lastRequest, isNull);
    });

    // ========================================================
    // TEST 2 - HTTPS ENFORCEMENT
    // ========================================================

    test('Non-HTTPS API request is blocked', () async {
      final adapter = MockHttpAdapter();
      final dio = createTestClient(adapter);

      addTearDown(() => dio.close(force: true));

      await expectLater(
        dio.get('http://example.test/auth/v1/settings'),
        throwsA(
          apiErrorMatcher('Untrusted API destination.'),
        ),
      );

      expect(adapter.requestCount, 0);
      expect(adapter.lastRequest, isNull);
    });

    // ========================================================
    // TEST 3 - REDIRECT PROTECTION
    // ========================================================

    test('Automatic redirects are disabled', () async {
      final adapter = MockHttpAdapter();
      final dio = createTestClient(adapter);

      addTearDown(() => dio.close(force: true));

      await dio.get(
        '/auth/v1/settings',
        options: Options(
          followRedirects: true,
          maxRedirects: 5,
        ),
      );

      expect(adapter.requestCount, 1);
      expect(adapter.lastRequest, isNotNull);
      expect(adapter.lastRequest!.followRedirects, isFalse);
      expect(adapter.lastRequest!.maxRedirects, 0);
    });

    // ========================================================
    // TEST 4 - MISSING AUTHENTICATION SERVICE
    // ========================================================

    test(
      'Protected request without authentication service is blocked',
      () async {
        final adapter = MockHttpAdapter();
        final dio = createTestClient(adapter);

        addTearDown(() => dio.close(force: true));

        await expectLater(
          dio.get('/rest/v1/inventory'),
          throwsA(
            apiErrorMatcher(
              'Authentication service is unavailable.',
            ),
          ),
        );

        expect(adapter.requestCount, 0);
        expect(adapter.lastRequest, isNull);
      },
    );

    // ========================================================
    // TEST 5 - EXPLICIT AUTHORIZATION RESTRICTION
    // ========================================================

    test(
      'Unauthorized explicit authorization is blocked',
      () async {
        final adapter = MockHttpAdapter();
        final dio = createTestClient(adapter);

        addTearDown(() => dio.close(force: true));

        await expectLater(
          dio.get(
            '/rest/v1/inventory',
            options: Options(
              headers: {
                'Authorization': 'Bearer dummy-explicit-token',
              },
            ),
          ),
          throwsA(
            apiErrorMatcher(
              'Explicit authorization is not allowed.',
            ),
          ),
        );

        expect(adapter.requestCount, 0);
        expect(adapter.lastRequest, isNull);
      },
    );

    // ========================================================
    // TEST 6 - LOGIN PROFILE RETRIEVAL
    // ========================================================

    test(
      'Profile request with explicit authorization is allowed',
      () async {
        final adapter = MockHttpAdapter();
        final dio = createTestClient(adapter);

        addTearDown(() => dio.close(force: true));

        final response = await dio.get(
          '/rest/v1/profiles',
          options: Options(
            headers: {
              'Authorization': 'Bearer dummy-login-token',
            },
          ),
        );

        expect(response.statusCode, 200);
        expect(adapter.requestCount, 1);

        expect(
          adapter.lastRequest!.headers['Authorization'],
          'Bearer dummy-login-token',
        );
      },
    );

    // ========================================================
    // TEST 7 - VALID AUTHENTICATED REQUEST
    // ========================================================

    test('Protected request uses managed access token', () async {
      final adapter = MockHttpAdapter();
      final sessionManager = SessionManager();

      sessionManager.startSession(
        accessToken: 'valid-access-token',
        refreshToken: 'valid-refresh-token',
        expiresIn: 3600,
      );

      int refreshCount = 0;

      final refreshService = SessionRefreshService(
        sessionManager,
        (token) async {
          refreshCount++;

          return {
            'access_token': 'refreshed-access-token',
            'refresh_token': 'refreshed-refresh-token',
            'expires_in': 3600,
          };
        },
      );

      final dio = createTestClient(
        adapter,
        refreshService: refreshService,
      );

      addTearDown(() => dio.close(force: true));

      final response = await dio.get('/rest/v1/inventory');

      expect(response.statusCode, 200);
      expect(adapter.requestCount, 1);
      expect(refreshCount, 0);

      expect(
        adapter.lastRequest!.headers['Authorization'],
        'Bearer valid-access-token',
      );
    });

    // ========================================================
    // TEST 8 - SESSION CHANGE PROTECTION
    // ========================================================

    test(
      'Session change during refresh blocks protected request',
      () async {
        final adapter = MockHttpAdapter();
        final sessionManager = SessionManager();

        sessionManager.startSession(
          accessToken: 'expired-access-token',
          refreshToken: 'old-refresh-token',
          expiresIn: 0,
        );

        final refreshStarted = Completer<void>();

        final refreshResponse =
            Completer<Map<String, dynamic>>();

        final refreshService = SessionRefreshService(
          sessionManager,
          (token) {
            refreshStarted.complete();

            return refreshResponse.future;
          },
        );

        final dio = createTestClient(
          adapter,
          refreshService: refreshService,
        );

        addTearDown(() => dio.close(force: true));

        final request = dio.get('/rest/v1/inventory');

        final assertion = expectLater(
          request,
          throwsA(isA<DioException>()),
        );

        await refreshStarted.future;

        sessionManager.clearSession();

        sessionManager.startSession(
          accessToken: 'new-login-access-token',
          refreshToken: 'new-login-refresh-token',
          expiresIn: 3600,
        );

        refreshResponse.complete({
          'access_token': 'old-session-refreshed-access',
          'refresh_token': 'old-session-refreshed-refresh',
          'expires_in': 3600,
        });

        await assertion;

        expect(adapter.requestCount, 0);
        expect(adapter.lastRequest, isNull);
        expect(sessionManager.hasSession, isTrue);

        expect(
          sessionManager.accessToken,
          'new-login-access-token',
        );

        expect(
          sessionManager.refreshToken,
          'new-login-refresh-token',
        );
      },
    );
  });
}
