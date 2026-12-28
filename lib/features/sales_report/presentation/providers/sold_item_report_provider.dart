import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';

import '../../data/datasources/sold_item_report_remote_datasource.dart';
import '../../data/repositories/sold_item_report_repository_impl.dart';

import '../../domain/entities/sales_report_query.dart';
import '../../domain/entities/sold_item_report.dart';
import '../../domain/repositories/sold_item_report_repository.dart';

final soldItemReportRepositoryProvider = Provider<SoldItemReportRepository>((
  ref,
) {
  const datasource = SoldItemReportRemoteDatasource();

  return SoldItemReportRepositoryImpl(datasource);
});

final soldItemReportProvider = FutureProvider.autoDispose
    .family<SoldItemReport, SalesReportQuery>((ref, query) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive || !user.isOwner) {
        throw StateError('Owner sold item report access required.');
      }

      final repository = ref.watch(soldItemReportRepositoryProvider);

      return repository.getSoldItemReport(query);
    });
