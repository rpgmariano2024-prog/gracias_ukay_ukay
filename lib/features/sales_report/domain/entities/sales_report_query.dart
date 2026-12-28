class SalesReportQuery {
  final DateTime dateFrom;
  final DateTime dateTo;

  SalesReportQuery({required DateTime dateFrom, required DateTime dateTo})
    : dateFrom = DateTime(dateFrom.year, dateFrom.month, dateFrom.day),
      dateTo = DateTime(dateTo.year, dateTo.month, dateTo.day) {
    if (this.dateFrom.isAfter(this.dateTo)) {
      throw ArgumentError('Invalid sales report date range.');
    }
  }

  String get dateFromParam => _formatDate(dateFrom);

  String get dateToParam => _formatDate(dateTo);

  static String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SalesReportQuery &&
          dateFrom == other.dateFrom &&
          dateTo == other.dateTo;

  @override
  int get hashCode => Object.hash(dateFrom, dateTo);
}
