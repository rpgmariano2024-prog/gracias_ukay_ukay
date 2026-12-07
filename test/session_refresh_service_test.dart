
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gracias_ukay_ukay/core/errors/api_exception.dart';
import 'package:gracias_ukay_ukay/core/storage/session_manager.dart';
import 'package:gracias_ukay_ukay/core/storage/session_refresh_service.dart';

void main() {
  late SessionManager sessionManager;

  setUp(() {
    sessionManager = SessionManager();
  });

  Map<String, dynamic> refreshedSession() {
    return {
      'access_token': 'new-access-token',
      'refresh_token': 'new-refresh-token',
      'expires_in': 3600,
    };
  }

  group('Session Refresh Service', () {
    test('Valid token does not require refresh', () async {
      sessionManager.saveSession(
        accessToken: 'valid-access-token',
        refreshToken: 'valid-refresh-token',
        expiresIn: 3600,
      );

      int refreshCount = 0;

      final service = SessionRefreshService(
        sessionManager,
        (token) async {
          refreshCount++;
          return refreshedSession();
        },
      );

      final token = await service.getValidAccessToken();

      expect(token, 'valid-access-token');
      expect(refreshCount, 0);
    });

    test('Expired token is refreshed', () async {
      sessionManager.saveSession(
        accessToken: 'expired-access-token',
        refreshToken: 'old-refresh-token',
        expiresIn: 0,
      );

      final service = SessionRefreshService(
        sessionManager,
        (token) async => refreshedSession(),
      );

      final token = await service.getValidAccessToken();

      expect(token, 'new-access-token');
      expect(sessionManager.refreshToken, 'new-refresh-token');
      expect(sessionManager.isAccessTokenExpired, isFalse);
    });

    test('Concurrent requests share one refresh', () async {
      sessionManager.saveSession(
        accessToken: 'expired-access-token',
        refreshToken: 'old-refresh-token',
        expiresIn: 0,
      );

      int refreshCount = 0;

      final completer = Completer<Map<String, dynamic>>();

      final service = SessionRefreshService(
        sessionManager,
        (token) {
          refreshCount++;
          return completer.future;
        },
      );

      final requests = [
        service.getValidAccessToken(),
        service.getValidAccessToken(),
        service.getValidAccessToken(),
      ];

      completer.complete(refreshedSession());

      final results = await Future.wait(requests);

      expect(refreshCount, 1);
      expect(results, List.filled(3, 'new-access-token'));
    });

    test('Logout prevents session restoration', () async {
      sessionManager.saveSession(
        accessToken: 'expired-access-token',
        refreshToken: 'old-refresh-token',
        expiresIn: 0,
      );

      final completer = Completer<Map<String, dynamic>>();

      final service = SessionRefreshService(
        sessionManager,
        (token) => completer.future,
      );

      final request = service.getValidAccessToken();

      final assertion = expectLater(
        request,
        throwsA(isA<StateError>()),
      );

      sessionManager.clearSession();

      completer.complete(refreshedSession());

      await assertion;

      expect(sessionManager.hasSession, isFalse);
    });

    test('Old refresh cannot overwrite a new session', () async {
      sessionManager.startSession(
        accessToken: 'old-access-token',
        refreshToken: 'old-refresh-token',
        expiresIn: 0,
      );

      final completer = Completer<Map<String, dynamic>>();

      final service = SessionRefreshService(
        sessionManager,
        (token) => completer.future,
      );

      final request = service.getValidAccessToken();

      final assertion = expectLater(
        request,
        throwsA(isA<StateError>()),
      );

      sessionManager.clearSession();

      sessionManager.startSession(
        accessToken: 'new-login-access-token',
        refreshToken: 'new-login-refresh-token',
        expiresIn: 3600,
      );

      completer.complete(refreshedSession());

      await assertion;

      expect(
        sessionManager.accessToken,
        'new-login-access-token',
      );

      expect(
        sessionManager.refreshToken,
        'new-login-refresh-token',
      );

      expect(sessionManager.hasSession, isTrue);
    });

    test('Different sessions use separate refresh requests', () async {
      sessionManager.startSession(
        accessToken: 'session-a-access',
        refreshToken: 'session-a-refresh',
        expiresIn: 0,
      );

      final completerA = Completer<Map<String, dynamic>>();
      final completerB = Completer<Map<String, dynamic>>();

      int refreshCount = 0;

      final service = SessionRefreshService(
        sessionManager,
        (token) {
          refreshCount++;

          if (token == 'session-a-refresh') {
            return completerA.future;
          }

          return completerB.future;
        },
      );

      final requestA = service.getValidAccessToken();

      final assertionA = expectLater(
        requestA,
        throwsA(isA<StateError>()),
      );

      sessionManager.clearSession();

      sessionManager.startSession(
        accessToken: 'session-b-access',
        refreshToken: 'session-b-refresh',
        expiresIn: 0,
      );

      final requestB = service.getValidAccessToken();

      expect(refreshCount, 2);

      completerA.complete(refreshedSession());

      await assertionA;

      final additionalRequestB = service.getValidAccessToken();

      expect(refreshCount, 2);

      completerB.complete({
        'access_token': 'session-b-new-access',
        'refresh_token': 'session-b-new-refresh',
        'expires_in': 3600,
      });

      expect(await requestB, 'session-b-new-access');
      expect(await additionalRequestB, 'session-b-new-access');

      expect(
        sessionManager.accessToken,
        'session-b-new-access',
      );

      expect(
        sessionManager.refreshToken,
        'session-b-new-refresh',
      );
    });

    test('Failed refresh preserves existing session', () async {
      sessionManager.saveSession(
        accessToken: 'expired-access-token',
        refreshToken: 'old-refresh-token',
        expiresIn: 0,
      );

      final service = SessionRefreshService(
        sessionManager,
        (token) async {
          throw StateError('Simulated connection failure');
        },
      );

      await expectLater(
        service.getValidAccessToken(),
        throwsA(isA<StateError>()),
      );

      expect(sessionManager.hasSession, isTrue);
      expect(sessionManager.accessToken, 'expired-access-token');
    });

    test('Connection error preserves session without notification', () async {
  sessionManager.startSession(
    accessToken: 'test-access-token',
    refreshToken: 'test-refresh-token',
    expiresIn: 0,
  );

  final generation = sessionManager.generation;

  int notificationCount = 0;

  sessionManager.onSessionInvalidated = () {
    notificationCount++;
  };

  final service = SessionRefreshService(
    sessionManager,
    (token) async {
      throw DioException(
        requestOptions: RequestOptions(
          path: '/auth/v1/token',
        ),
        type: DioExceptionType.connectionError,
      );
    },
  );

  await expectLater(
    service.getValidAccessToken(),
    throwsA(
      isA<ApiException>().having(
        (error) => error.isInvalidSession,
        'isInvalidSession',
        false,
      ),
    ),
  );

  expect(sessionManager.hasSession, isTrue);
  expect(sessionManager.accessToken, 'test-access-token');
  expect(sessionManager.refreshToken, 'test-refresh-token');
  expect(sessionManager.generation, generation);
  expect(notificationCount, 0);
});
    test(
      'Invalid refresh token clears session and notifies listener',
      () async {
        sessionManager.startSession(
          accessToken: 'test-access-token',
          refreshToken: 'test-refresh-token',
          expiresIn: 0,
        );

        int notificationCount = 0;

        sessionManager.onSessionInvalidated = () {
          notificationCount++;
        };

        final service = SessionRefreshService(
          sessionManager,
          (refreshToken) async {
            final requestOptions = RequestOptions(
              path: '/auth/v1/token',
            );

            throw DioException(
              requestOptions: requestOptions,
              type: DioExceptionType.badResponse,
              response: Response<dynamic>(
                requestOptions: requestOptions,
                statusCode: 400,
                data: {
                  'error_code': 'refresh_token_not_found',
                },
              ),
            );
          },
        );

        await expectLater(
          service.getValidAccessToken(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.isInvalidSession,
              'isInvalidSession',
              true,
            ),
          ),
        );

        expect(sessionManager.hasSession, isFalse);
        expect(sessionManager.accessToken, isNull);
        expect(sessionManager.refreshToken, isNull);
        expect(sessionManager.expiresAt, isNull);
        expect(notificationCount, 1);
      },
    );
 test('Old invalid refresh cannot clear a new session', () async {
  sessionManager.startSession(
    accessToken: 'old-access-token',
    refreshToken: 'shared-refresh-token',
    expiresIn: 0,
  );

  final completer = Completer<Map<String, dynamic>>();

  int notificationCount = 0;

  sessionManager.onSessionInvalidated = () {
    notificationCount++;
  };

  final service = SessionRefreshService(
    sessionManager,
    (token) => completer.future,
  );

  final request = service.getValidAccessToken();

  final assertion = expectLater(
    request,
    throwsA(isA<ApiException>()),
  );

  sessionManager.clearSession();

  sessionManager.startSession(
    accessToken: 'new-access-token',
    refreshToken: 'shared-refresh-token',
    expiresIn: 3600,
  );

  final generation = sessionManager.generation;

  final requestOptions = RequestOptions(
    path: '/auth/v1/token',
  );

  completer.completeError(
    DioException(
      requestOptions: requestOptions,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: requestOptions,
        statusCode: 400,
        data: {
          'error_code': 'refresh_token_not_found',
        },
      ),
    ),
  );

  await assertion;

  expect(sessionManager.hasSession, isTrue);
  expect(sessionManager.accessToken, 'new-access-token');
  expect(sessionManager.refreshToken, 'shared-refresh-token');
  expect(sessionManager.generation, generation);
  expect(notificationCount, 0);
});
  });
}
