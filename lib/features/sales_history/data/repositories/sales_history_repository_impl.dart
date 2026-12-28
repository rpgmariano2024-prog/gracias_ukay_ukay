import '../../domain/entities/sales_history_page.dart';
import '../../domain/entities/sales_history_query.dart';
import '../../domain/repositories/sales_history_repository.dart';

import '../datasources/sales_history_remote_datasource.dart';
import '../../domain/entities/sales_history_details.dart';

// ==================================================
// SALES HISTORY REPOSITORY IMPLEMENTATION
// ==================================================

class SalesHistoryRepositoryImpl implements SalesHistoryRepository {
  final SalesHistoryRemoteDatasource datasource;

  const SalesHistoryRepositoryImpl(this.datasource);

  // ==================================================
  // GET SALES HISTORY
  // ==================================================

  @override
  Future<SalesHistoryPage> getSalesHistory(SalesHistoryQuery query) async {
    final records = await datasource.getSalesHistory(query);

    return SalesHistoryPage(
      transactions: records.take(query.pageSize).toList(),

      hasMore: records.length > query.pageSize,
    );
  }
  // ==================================================
  // GET SALES HISTORY DETAILS
  // ==================================================

  @override
  Future<SalesHistoryDetails> getSalesHistoryDetails(String transactionId) {
    return datasource.getSalesHistoryDetails(transactionId);
  }
}
