import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/business_information_remote_datasource.dart';
import '../../data/repositories/business_information_repository_impl.dart';
import '../../domain/entities/business_information.dart';
import '../../domain/repositories/business_information_repository.dart';

// ==================================================
// REPOSITORY PROVIDER
// ==================================================

final businessInformationRepositoryProvider =
    Provider<BusinessInformationRepository>((ref) {
      const datasource = BusinessInformationRemoteDatasource();

      return BusinessInformationRepositoryImpl(datasource);
    });

// ==================================================
// READ BUSINESS INFORMATION
// ==================================================

final businessInformationProvider =
    FutureProvider.autoDispose<BusinessInformation>((ref) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        throw StateError('Active account required.');
      }

      final repository = ref.watch(businessInformationRepositoryProvider);

      return repository.getBusinessInformation();
    });

// ==================================================
// BUSINESS INFORMATION CONTROLLER
// ==================================================

final businessInformationControllerProvider =
    NotifierProvider<BusinessInformationController, AsyncValue<void>>(
      BusinessInformationController.new,
    );

class BusinessInformationController extends Notifier<AsyncValue<void>> {
  bool _saving = false;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  // ==================================================
  // SAVE BUSINESS INFORMATION - OWNER ONLY
  // ==================================================

  Future<BusinessInformation> saveBusinessInformation({
    required String businessName,
    required String businessAddress,
    String? contactNumber,
  }) async {
    final user = ref.read(authProvider).asData?.value;

    if (user == null || !user.isActive || !user.isOwner) {
      throw StateError('Owner access required.');
    }

    if (_saving) {
      throw StateError('Business information is already being saved.');
    }

    final name = businessName.trim();
    final address = businessAddress.trim();
    final contact = contactNumber?.trim();

    if (name.isEmpty || name.length > 120) {
      throw ArgumentError('Enter a valid business name.');
    }

    if (address.isEmpty || address.length > 400) {
      throw ArgumentError('Enter a valid business address.');
    }

    if (contact != null && contact.length > 40) {
      throw ArgumentError('Contact number is too long.');
    }

    final repository = ref.read(businessInformationRepositoryProvider);

    _saving = true;
    state = const AsyncLoading();

    try {
      final result = await repository.updateBusinessInformation(
        businessName: name,
        businessAddress: address,
        contactNumber: contact == null || contact.isEmpty ? null : contact,
      );

      state = const AsyncData(null);

      ref.invalidate(businessInformationProvider);

      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    } finally {
      _saving = false;
    }
  }
}
