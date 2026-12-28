import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';

import '../../data/datasources/sales_report_remote_datasource.dart';
import '../../data/repositories/sales_report_repository_impl.dart';

import '../../domain/entities/sales_report.dart';
import '../../domain/entities/sales_report_query.dart';
import '../../domain/repositories/sales_report_repository.dart';

final salesReportRepositoryProvider = Provider<SalesReportRepository>((ref) {
  const datasource = SalesReportRemoteDatasource();

  return SalesReportRepositoryImpl(datasource);
});

final salesReportProvider = FutureProvider.autoDispose
    .family<SalesReport, SalesReportQuery>((ref, query) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive || !user.isOwner) {
        throw StateError('Owner sales report access required.');
      }

      final repository = ref.watch(salesReportRepositoryProvider);

      return repository.getSalesReport(query);
    });
