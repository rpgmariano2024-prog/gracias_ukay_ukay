import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/account_revalidation_provider.dart';
import '../../../../core/storage/session_provider.dart';

import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(sessionManagerProvider),
  );
});

final signInUseCaseProvider = Provider<SignIn>((ref) {
  return SignIn(ref.watch(authRepositoryProvider));
});

final signOutUseCaseProvider = Provider<SignOut>((ref) {
  return SignOut(ref.watch(authRepositoryProvider));
});

final authProvider = AsyncNotifierProvider<AuthNotifier, AppUser?>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AppUser?> {
  Timer? _accountRevalidationTimer;

  void _startAccountRevalidation() {
    _stopAccountRevalidation();

    _accountRevalidationTimer = Timer.periodic(const Duration(minutes: 5), (
      _,
    ) async {
      final currentUser = state.asData?.value;

      if (currentUser == null) {
        return;
      }

      try {
        await ref.read(accountRevalidationProvider).revalidate(currentUser);
      } catch (_) {
        // Temporary validation failures must not
        // automatically invalidate the session.
      }
    });
  }

  void _stopAccountRevalidation() {
    _accountRevalidationTimer?.cancel();
    _accountRevalidationTimer = null;
  }

  @override
  @override
  Future<AppUser?> build() {
    final sessionManager = ref.watch(sessionManagerProvider);

    void handleInvalidSession() {
      _stopAccountRevalidation();
      state = const AsyncData(null);
    }

    sessionManager.onSessionInvalidated = handleInvalidSession;

    listenSelf((previous, next) {
      final previousUser = previous?.asData?.value;
      final currentUser = next.asData?.value;

      if (currentUser == null) {
        _stopAccountRevalidation();
        return;
      }

      if (previousUser?.id != currentUser.id ||
          _accountRevalidationTimer == null) {
        _startAccountRevalidation();
      }
    });

    ref.onDispose(() {
      _stopAccountRevalidation();

      if (sessionManager.onSessionInvalidated == handleInvalidSession) {
        sessionManager.onSessionInvalidated = null;
      }
    });

    return ref.watch(authRepositoryProvider).getCurrentUser();
  }

  Future<void> signIn({required String email, required String password}) async {
    if (state.isLoading || state.value != null) return;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      return ref.read(signInUseCaseProvider)(email: email, password: password);
    });
  }

  Future<void> signOut() async {
    if (state.isLoading) return;

    state = const AsyncLoading();

    state = await AsyncValue.guard<AppUser?>(() async {
      await ref.read(signOutUseCaseProvider)();
      return null;
    });
  }
}
