import '../entities/sales_history_page.dart';
import '../entities/sales_history_query.dart';
import '../entities/sales_history_details.dart';

// ==================================================
// SALES HISTORY REPOSITORY
// ==================================================

abstract class SalesHistoryRepository {
  Future<SalesHistoryPage> getSalesHistory(SalesHistoryQuery query);

  Future<SalesHistoryDetails> getSalesHistoryDetails(String transactionId);
}
