import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/brand_remote_datasource.dart';
import '../../data/repositories/brand_repository_impl.dart';
import '../../domain/entities/brand.dart';
import '../../domain/repositories/brand_repository.dart';

final brandRepositoryProvider = Provider<BrandRepository>((ref) {
  return const BrandRepositoryImpl(BrandRemoteDatasource());
});

final brandMasterListProvider = FutureProvider.autoDispose<List<Brand>>((
  ref,
) async {
  final user = ref.watch(authProvider).asData?.value;

  if (user == null || !user.isActive || !user.isOwner) {
    throw StateError('Owner access required.');
  }

  return ref.watch(brandRepositoryProvider).getBrandMasterList();
});

final activeBrandsProvider = FutureProvider.autoDispose<List<BrandOption>>((
  ref,
) async {
  final user = ref.watch(authProvider).asData?.value;

  if (user == null || !user.isActive) {
    throw StateError('Active account required.');
  }

  return ref.watch(brandRepositoryProvider).getActiveBrands();
});

final brandControllerProvider =
    NotifierProvider<BrandController, AsyncValue<void>>(BrandController.new);

class BrandController extends Notifier<AsyncValue<void>> {
  bool _saving = false;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<Brand> saveBrand({
    String? brandId,
    required String brandName,
    required String brandPrefix,
    bool isActive = true,
  }) async {
    final user = ref.read(authProvider).asData?.value;

    if (user == null || !user.isActive || !user.isOwner) {
      throw StateError('Owner access required.');
    }

    if (_saving) {
      throw StateError('Brand is already being saved.');
    }

    final name = brandName.trim().toUpperCase();
    final prefix = brandPrefix.trim().toUpperCase();

    if (name.isEmpty || name.length > 100) {
      throw ArgumentError('Enter a valid brand name.');
    }

    if (!RegExp(r'^[A-Z]{2,5}$').hasMatch(prefix)) {
      throw ArgumentError('Brand prefix must contain 2 to 5 letters.');
    }

    if (brandId != null && brandId.trim().isEmpty) {
      throw ArgumentError('Invalid brand ID.');
    }

    final repository = ref.read(brandRepositoryProvider);

    _saving = true;
    state = const AsyncLoading();

    try {
      final result = brandId == null
          ? await repository.createBrand(brandName: name, brandPrefix: prefix)
          : await repository.updateBrand(
              brandId: brandId,
              brandName: name,
              brandPrefix: prefix,
              isActive: isActive,
            );

      state = const AsyncData(null);

      ref.invalidate(brandMasterListProvider);
      ref.invalidate(activeBrandsProvider);

      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    } finally {
      _saving = false;
    }
  }
}
