// ==================================================
// SALES HISTORY QUERY
// ==================================================

class SalesHistoryQuery {
  final String search;

  final DateTime? dateFrom;
  final DateTime? dateTo;

  final String transactionStatus;

  final int pageIndex;
  final int pageSize;

  const SalesHistoryQuery({
    this.search = '',
    this.dateFrom,
    this.dateTo,
    this.transactionStatus = 'ALL',
    this.pageIndex = 0,
    this.pageSize = 50,
  });

  // ==================================================
  // PROVIDER FAMILY EQUALITY
  // ==================================================

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SalesHistoryQuery &&
            other.search == search &&
            other.dateFrom == dateFrom &&
            other.dateTo == dateTo &&
            other.transactionStatus == transactionStatus &&
            other.pageIndex == pageIndex &&
            other.pageSize == pageSize;
  }

  @override
  int get hashCode => Object.hash(
    search,
    dateFrom,
    dateTo,
    transactionStatus,
    pageIndex,
    pageSize,
  );
}
