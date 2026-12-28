import '../../../../core/config/api_client.dart';

import '../../domain/entities/sales_history_query.dart';
import '../models/sales_history_transaction_model.dart';
import '../models/sales_history_details_model.dart';

// ==================================================
// SALES HISTORY REMOTE DATASOURCE
// ==================================================

class SalesHistoryRemoteDatasource {
  const SalesHistoryRemoteDatasource();

  // ==================================================
  // DATE PARAMETER
  // ==================================================

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');

    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // ==================================================
  // GET SALES HISTORY
  // ==================================================

  Future<List<SalesHistoryTransactionModel>> getSalesHistory(
    SalesHistoryQuery query,
  ) async {
    if (query.pageIndex < 0 || query.pageSize < 1 || query.pageSize > 100) {
      throw ArgumentError('Invalid sales history page.');
    }

    final search = query.search.trim();

    final status = query.transactionStatus.trim().toUpperCase();

    final response = await ApiClient.dio.get(
      '/rest/v1/rpc/get_sales_history',

      queryParameters: <String, dynamic>{
        if (search.isNotEmpty) 'p_search': search,

        if (query.dateFrom != null) 'p_date_from': _formatDate(query.dateFrom!),

        if (query.dateTo != null) 'p_date_to': _formatDate(query.dateTo!),

        if (status.isNotEmpty && status != 'ALL')
          'p_transaction_status': status,

        'order': 'created_at.desc,id.desc',

        'limit': query.pageSize + 1,

        'offset': query.pageIndex * query.pageSize,
      },
    );

    final data = response.data;

    if (data is! List) {
      throw const FormatException('Invalid sales history response.');
    }

    return data.map((row) {
      if (row is! Map) {
        throw const FormatException('Invalid sales history transaction.');
      }

      return SalesHistoryTransactionModel.fromJson(
        Map<String, dynamic>.from(row),
      );
    }).toList();
  }
  // ==================================================
  // GET SALES HISTORY DETAILS
  // ==================================================

  Future<SalesHistoryDetailsModel> getSalesHistoryDetails(
    String transactionId,
  ) async {
    final id = transactionId.trim();

    if (id.isEmpty) {
      throw ArgumentError('Transaction ID is required.');
    }

    final response = await ApiClient.dio.get(
      '/rest/v1/rpc/get_sales_history_details',
      queryParameters: <String, dynamic>{'p_transaction_id': id},
    );

    final data = response.data;

    if (data is! Map) {
      throw const FormatException('Invalid sales history details response.');
    }

    return SalesHistoryDetailsModel.fromJson(Map<String, dynamic>.from(data));
  }
}
