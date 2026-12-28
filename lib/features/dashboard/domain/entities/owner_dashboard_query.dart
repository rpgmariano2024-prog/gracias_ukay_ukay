class OwnerDashboardQuery {
  final DateTime dateFrom;
  final DateTime dateTo;

  OwnerDashboardQuery({required DateTime dateFrom, required DateTime dateTo})
    : dateFrom = _dateOnly(dateFrom),
      dateTo = _dateOnly(dateTo) {
    if (this.dateFrom.isAfter(this.dateTo)) {
      throw ArgumentError('Invalid dashboard date range.');
    }
  }

  static DateTime manilaToday() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));

    return _dateOnly(now);
  }

  static DateTime _dateOnly(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  String get dateFromParam => formatDate(dateFrom);
  String get dateToParam => formatDate(dateTo);

  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OwnerDashboardQuery &&
          dateFrom == other.dateFrom &&
          dateTo == other.dateTo;

  @override
  int get hashCode => Object.hash(dateFrom, dateTo);
}
