import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/providers/permission_provider.dart';
import '../../../inventory/presentation/providers/inventory_provider.dart';
import '../../data/datasources/sales_transaction_remote_datasource.dart';
import '../../data/repositories/sales_transaction_repository_impl.dart';
import '../../domain/entities/sales_bale.dart';
import '../../domain/entities/sales_transaction.dart';
import '../../domain/repositories/sales_transaction_repository.dart';
import '../../../sales_history/presentation/providers/sales_history_provider.dart';

// ==================================================
// REPOSITORY PROVIDER
// ==================================================

final salesTransactionRepositoryProvider = Provider<SalesTransactionRepository>(
  (ref) {
    const datasource = SalesTransactionRemoteDatasource();

    return SalesTransactionRepositoryImpl(datasource);
  },
);

// ==================================================
// AVAILABLE SALES BALES
// ==================================================

final availableSalesBalesProvider = FutureProvider.autoDispose<List<SalesBale>>(
  (ref) async {
    final authState = ref.watch(authProvider);
    final user = authState.asData?.value;

    if (user == null || !user.isActive) {
      return <SalesBale>[];
    }

    final permissions = await ref.watch(permissionProvider.future);

    if (!permissions.contains('CREATE_TRANSACTION')) {
      return <SalesBale>[];
    }

    final repository = ref.watch(salesTransactionRepositoryProvider);

    return repository.getAvailableSalesBales();
  },
);

// ==================================================
// RESUMABLE SALES TRANSACTIONS
// ==================================================

final resumableSalesTransactionsProvider =
    FutureProvider.autoDispose<List<SalesTransaction>>((ref) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        return <SalesTransaction>[];
      }

      final permissions = await ref.watch(permissionProvider.future);

      if (!permissions.contains('RESUME_TRANSACTION')) {
        return <SalesTransaction>[];
      }

      final repository = ref.watch(salesTransactionRepositoryProvider);

      return repository.getResumableSalesTransactions();
    });

// ==================================================
// SALES TRANSACTION DETAILS
// ==================================================

final salesTransactionDetailsProvider = FutureProvider.autoDispose
    .family<SalesTransactionDetails, String>((ref, transactionId) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        throw StateError('Authentication required.');
      }

      final permissions = await ref.watch(permissionProvider.future);

      if (!permissions.contains('RESUME_TRANSACTION')) {
        throw StateError('Resume transaction access required.');
      }

      final repository = ref.watch(salesTransactionRepositoryProvider);

      return repository.getResumableSalesTransactionDetails(
        transactionId: transactionId,
      );
    });

// ==================================================
// REQUEST ID GENERATOR
// ==================================================

String _generateSalesRequestId() {
  final random = Random.secure();

  final bytes = List<int>.generate(16, (_) => random.nextInt(256));

  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();

  return '${hex.substring(0, 8)}-'
      '${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}

// ==================================================
// PENDING SALES OPERATION
// ==================================================

class _PendingSalesOperation {
  final String userId;
  final Set<String> permissions;
  final bool ownerOnly;

  final Future<SalesOperationResult> Function(
    SalesTransactionRepository repository,
  )
  execute;

  const _PendingSalesOperation({
    required this.userId,
    required this.permissions,
    required this.execute,
    this.ownerOnly = false,
  });
}

// ==================================================
// SALES TRANSACTION CONTROLLER PROVIDER
// ==================================================

final salesTransactionControllerProvider =
    NotifierProvider<
      SalesTransactionController,
      AsyncValue<SalesOperationResult?>
    >(SalesTransactionController.new);

// ==================================================
// SALES TRANSACTION CONTROLLER
// ==================================================

class SalesTransactionController
    extends Notifier<AsyncValue<SalesOperationResult?>> {
  _PendingSalesOperation? _pendingOperation;

  bool _isSubmitting = false;

  bool get isSubmitting => _isSubmitting;

  bool get hasPendingOperation => _pendingOperation != null;

  @override
  AsyncValue<SalesOperationResult?> build() {
    return const AsyncData(null);
  }

  // ==================================================
  // PERMISSION VALIDATION
  // ==================================================

  Future<void> _validateAccess(_PendingSalesOperation operation) async {
    final user = ref.read(authProvider).asData?.value;

    if (user == null || !user.isActive) {
      throw StateError('Authentication required.');
    }

    if (user.id != operation.userId) {
      throw StateError('This operation belongs to another user.');
    }

    if (operation.ownerOnly && !user.isOwner) {
      throw StateError('Owner access required.');
    }

    final permissions = await ref.read(permissionProvider.future);

    final currentUser = ref.read(authProvider).asData?.value;

    if (currentUser == null ||
        !currentUser.isActive ||
        currentUser.id != operation.userId) {
      throw StateError('User session has changed.');
    }

    for (final permission in operation.permissions) {
      if (!permissions.contains(permission)) {
        throw StateError('Permission required: $permission');
      }
    }
  }

  // ==================================================
  // START NEW OPERATION
  // ==================================================

  Future<SalesOperationResult> _startOperation({
    required Set<String> permissions,
    required Future<SalesOperationResult> Function(
      SalesTransactionRepository repository,
    )
    execute,
    bool ownerOnly = false,
  }) async {
    if (_isSubmitting) {
      throw StateError('A sales operation is already processing.');
    }

    if (_pendingOperation != null) {
      throw StateError('Retry the pending operation before starting another.');
    }

    final user = ref.read(authProvider).asData?.value;

    if (user == null || !user.isActive) {
      throw StateError('Authentication required.');
    }

    final operation = _PendingSalesOperation(
      userId: user.id,
      permissions: Set<String>.unmodifiable(permissions),
      ownerOnly: ownerOnly,
      execute: execute,
    );

    return _executeOperation(operation);
  }

  // ==================================================
  // EXECUTE OPERATION
  // ==================================================

  Future<SalesOperationResult> _executeOperation(
    _PendingSalesOperation operation,
  ) async {
    if (_isSubmitting) {
      throw StateError('A sales operation is already processing.');
    }

    _isSubmitting = true;

    state = const AsyncLoading();

    try {
      await _validateAccess(operation);

      final repository = ref.read(salesTransactionRepositoryProvider);

      _pendingOperation = operation;

      final result = await operation.execute(repository);

      _pendingOperation = null;

      state = AsyncData(result);

      _refreshSalesData(result.transactionId);

      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);

      rethrow;
    } finally {
      _isSubmitting = false;
    }
  }

  // ==================================================
  // RETRY PENDING OPERATION
  // ==================================================

  Future<SalesOperationResult> retryPendingOperation() async {
    final operation = _pendingOperation;

    if (operation == null) {
      throw StateError('There is no pending sales operation.');
    }

    return _executeOperation(operation);
  }

  // ==================================================
  // REFRESH SALES AND INVENTORY DATA
  // ==================================================

  void _refreshSalesData(String transactionId) {
    ref.invalidate(availableSalesBalesProvider);
    ref.invalidate(salesHistoryProvider);
    ref.invalidate(salesHistoryDetailsProvider(transactionId));

    ref.invalidate(resumableSalesTransactionsProvider);

    ref.invalidate(salesTransactionDetailsProvider(transactionId));

    ref.invalidate(inventoryBalesProvider);
  }

  // ==================================================
  // CREATE UNPAID SALES ORDER
  // ==================================================

  Future<SalesOperationResult> createSalesOrder({
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
  }) async {
    final requestId = _generateSalesRequestId();

    final selectedBaleIds = List<String>.unmodifiable(baleIds);

    return _startOperation(
      permissions: {'CREATE_TRANSACTION'},
      execute: (repository) {
        return repository.createSalesOrder(
          requestId: requestId,
          customerName: customerName,
          contactNumber: contactNumber,
          baleIds: selectedBaleIds,
        );
      },
    );
  }

  // ==================================================
  // CREATE PAID SALES ORDER
  // ==================================================

  Future<SalesOperationResult> createPaidSalesOrder({
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  }) async {
    final orderRequestId = _generateSalesRequestId();

    final paymentRequestId = _generateSalesRequestId();

    final selectedBaleIds = List<String>.unmodifiable(baleIds);

    return _startOperation(
      permissions: {'CREATE_TRANSACTION', 'RECORD_PAYMENT'},
      execute: (repository) {
        return repository.createPaidSalesOrder(
          orderRequestId: orderRequestId,
          paymentRequestId: paymentRequestId,
          customerName: customerName,
          contactNumber: contactNumber,
          baleIds: selectedBaleIds,
          paymentMethod: paymentMethod,
          cashReceived: cashReceived,
          referenceNumber: referenceNumber,
        );
      },
    );
  }

  // ==================================================
  // RECORD SALES PAYMENT
  // ==================================================

  Future<SalesOperationResult> recordSalesPayment({
    required String transactionId,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  }) async {
    final requestId = _generateSalesRequestId();

    return _startOperation(
      permissions: {'RECORD_PAYMENT'},
      execute: (repository) {
        return repository.recordSalesPayment(
          requestId: requestId,
          transactionId: transactionId,
          paymentMethod: paymentMethod,
          cashReceived: cashReceived,
          referenceNumber: referenceNumber,
        );
      },
    );
  }

  // ==================================================
  // CONFIRM SALES RELEASE
  // ==================================================

  Future<SalesOperationResult> confirmSalesRelease({
    required String transactionId,
    required String deliveryMethod,
    required String receiverName,
    required DateTime dateReleased,
  }) async {
    final requestId = _generateSalesRequestId();

    return _startOperation(
      permissions: {'CONFIRM_RELEASE'},
      execute: (repository) {
        return repository.confirmSalesRelease(
          requestId: requestId,
          transactionId: transactionId,
          deliveryMethod: deliveryMethod,
          receiverName: receiverName,
          dateReleased: dateReleased,
        );
      },
    );
  }

  // ==================================================
  // CANCEL SALES ORDER - OWNER ONLY
  // ==================================================

  Future<SalesOperationResult> cancelSalesOrder({
    required String transactionId,
    String? cancellationReason,
  }) async {
    final requestId = _generateSalesRequestId();

    return _startOperation(
      permissions: <String>{},
      ownerOnly: true,
      execute: (repository) {
        return repository.cancelSalesOrder(
          requestId: requestId,
          transactionId: transactionId,
          cancellationReason: cancellationReason,
        );
      },
    );
  }
}
