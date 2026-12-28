import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/providers/permission_provider.dart';
import '../../data/datasources/sales_invoice_remote_datasource.dart';
import '../../data/repositories/sales_invoice_repository_impl.dart';
import '../../domain/entities/sales_invoice.dart';
import '../../domain/repositories/sales_invoice_repository.dart';

final salesInvoiceRepositoryProvider = Provider<SalesInvoiceRepository>((ref) {
  const datasource = SalesInvoiceRemoteDatasource();

  return SalesInvoiceRepositoryImpl(datasource);
});

final salesInvoiceProvider = FutureProvider.autoDispose
    .family<SalesInvoice, String>((ref, transactionId) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        throw StateError('Active account required.');
      }

      final permissions = await ref.watch(permissionProvider.future);

      if (!permissions.contains('RECORD_PAYMENT') &&
          !permissions.contains('CONFIRM_RELEASE')) {
        throw StateError('Sales invoice access required.');
      }

      final repository = ref.watch(salesInvoiceRepositoryProvider);

      return repository.getSalesInvoice(transactionId: transactionId);
    });
