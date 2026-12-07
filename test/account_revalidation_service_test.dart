import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:gracias_ukay_ukay/core/storage/account_revalidation_service.dart';
import 'package:gracias_ukay_ukay/core/storage/session_manager.dart';
import 'package:gracias_ukay_ukay/core/storage/session_refresh_service.dart';
import 'package:gracias_ukay_ukay/features/authentication/domain/entities/app_user.dart';

void main() {
  late SessionManager sessionManager;
  late SessionRefreshService refreshService;
  late int invalidationCount;

  const currentUser = AppUser(
    id: 'test-user',
    fullName: 'Test Owner',
    role: 'OWNER',
    isActive: true,
  );

  void startSession() {
    sessionManager.startSession(
      accessToken: 'dummy-access-token',
      refreshToken: 'dummy-refresh-token',
      expiresIn: 3600,
    );
  }

  setUp(() {
    sessionManager = SessionManager();
    invalidationCount = 0;

    sessionManager.onSessionInvalidated = () {
      invalidationCount++;
    };

    startSession();

    refreshService = SessionRefreshService(sessionManager, (_) async {
      return {
        'access_token': 'refreshed-access-token',
        'refresh_token': 'refreshed-refresh-token',
        'expires_in': 3600,
      };
    });
  });

  AccountRevalidationService createService(AccountProfileRequest request) {
    return AccountRevalidationService(sessionManager, refreshService, request);
  }

  group('Account Revalidation Service', () {
    // TEST 1 - ACTIVE ACCOUNT

    test('Active account retains session', () async {
      final service = createService((userId, accessToken) async {
        expect(userId, currentUser.id);
        expect(accessToken, 'dummy-access-token');

        return currentUser;
      });

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.valid);
      expect(sessionManager.hasSession, isTrue);
      expect(invalidationCount, 0);
    });

    // TEST 2 - INACTIVE ACCOUNT

    test('Inactive account invalidates session', () async {
      final service = createService(
        (_, _) async => const AppUser(
          id: 'test-user',
          fullName: 'Test Owner',
          role: 'OWNER',
          isActive: false,
        ),
      );

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.invalidated);
      expect(sessionManager.hasSession, isFalse);
      expect(invalidationCount, 1);
    });

    // TEST 3 - MISSING PROFILE

    test('Missing profile invalidates session', () async {
      final service = createService((_, _) async => null);

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.invalidated);
      expect(sessionManager.hasSession, isFalse);
      expect(invalidationCount, 1);
    });

    // TEST 4 - CHANGED ROLE

    test('Changed role invalidates session', () async {
      final service = createService(
        (_, _) async => const AppUser(
          id: 'test-user',
          fullName: 'Test Owner',
          role: 'ADMIN',
          isActive: true,
        ),
      );

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.invalidated);
      expect(sessionManager.hasSession, isFalse);
      expect(invalidationCount, 1);
    });

    // TEST 5 - INVALID ROLE

    test('Invalid role invalidates session', () async {
      final service = createService(
        (_, _) async => const AppUser(
          id: 'test-user',
          fullName: 'Test Owner',
          role: 'UNKNOWN',
          isActive: true,
        ),
      );

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.invalidated);
      expect(sessionManager.hasSession, isFalse);
      expect(invalidationCount, 1);
    });

    // TEST 6 - NO ACTIVE SESSION

    test('No active session skips validation', () async {
      sessionManager.clearSession();

      int requestCount = 0;

      final service = createService((_, _) async {
        requestCount++;
        return currentUser;
      });

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.skipped);
      expect(requestCount, 0);
      expect(invalidationCount, 0);
    });

    // TEST 7 - CONCURRENT VALIDATION

    test('Duplicate validation request is skipped', () async {
      final requestStarted = Completer<void>();
      final response = Completer<AppUser?>();

      int requestCount = 0;

      final service = createService((_, _) {
        requestCount++;
        requestStarted.complete();

        return response.future;
      });

      final firstCheck = service.revalidate(currentUser);

      await requestStarted.future;

      final secondResult = await service.revalidate(currentUser);

      expect(secondResult, AccountRevalidationResult.skipped);

      response.complete(currentUser);

      expect(await firstCheck, AccountRevalidationResult.valid);

      expect(requestCount, 1);
      expect(invalidationCount, 0);
    });

    // TEST 8 - SESSION CHANGE PROTECTION

    test('Old validation cannot invalidate new session', () async {
      final requestStarted = Completer<void>();
      final response = Completer<AppUser?>();

      final service = createService((_, _) {
        requestStarted.complete();

        return response.future;
      });

      final pendingCheck = service.revalidate(currentUser);

      await requestStarted.future;

      sessionManager.clearSession();

      sessionManager.startSession(
        accessToken: 'new-access-token',
        refreshToken: 'new-refresh-token',
        expiresIn: 3600,
      );

      response.complete(null);

      final result = await pendingCheck;

      expect(result, AccountRevalidationResult.skipped);
      expect(sessionManager.hasSession, isTrue);
      expect(sessionManager.accessToken, 'new-access-token');
      expect(invalidationCount, 0);
    });

    // TEST 9 - TEMPORARY REQUEST FAILURE

    test('Temporary request failure retains session', () async {
      final service = createService((_, _) async {
        throw StateError('Simulated connection failure.');
      });

      await expectLater(
        service.revalidate(currentUser),
        throwsA(isA<StateError>()),
      );

      expect(sessionManager.hasSession, isTrue);
      expect(invalidationCount, 0);
    });

    // TEST 10 - PROFILE IDENTITY MISMATCH

    test('Mismatched user identity invalidates session', () async {
      final service = createService(
        (_, _) async => const AppUser(
          id: 'different-user',
          fullName: 'Different User',
          role: 'OWNER',
          isActive: true,
        ),
      );

      final result = await service.revalidate(currentUser);

      expect(result, AccountRevalidationResult.invalidated);
      expect(sessionManager.hasSession, isFalse);
      expect(invalidationCount, 1);
    });
  });
}
