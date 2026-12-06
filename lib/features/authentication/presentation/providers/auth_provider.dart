
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';

final authRemoteDataSourceProvider =
    Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource();
});

final authRepositoryProvider =
    Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
  );
});

final signInUseCaseProvider = Provider<SignIn>((ref) {
  return SignIn(ref.watch(authRepositoryProvider));
});

final signOutUseCaseProvider = Provider<SignOut>((ref) {
  return SignOut(ref.watch(authRepositoryProvider));
});

final authProvider =
    AsyncNotifierProvider<AuthNotifier, AppUser?>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() {
    return ref.watch(authRepositoryProvider).getCurrentUser();
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (state.isLoading || state.value != null) return;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      return ref.read(signInUseCaseProvider)(
        email: email,
        password: password,
      );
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
