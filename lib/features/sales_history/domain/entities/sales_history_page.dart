import '../../../sales_transaction/domain/entities/sales_transaction.dart';

// ==================================================
// SALES HISTORY PAGE
// ==================================================

class SalesHistoryPage {
  final List<SalesTransaction> transactions;
  final bool hasMore;

  const SalesHistoryPage({required this.transactions, required this.hasMore});
}
