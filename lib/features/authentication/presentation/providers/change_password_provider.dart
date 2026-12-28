import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/change_password_remote_datasource.dart';
import '../../data/repositories/change_password_repository_impl.dart';
import '../../domain/repositories/change_password_repository.dart';

final changePasswordRepositoryProvider = Provider<ChangePasswordRepository>(
  (ref) => const ChangePasswordRepositoryImpl(ChangePasswordRemoteDatasource()),
);
