import 'dart:convert';
import 'dart:typed_data';

import '../../domain/entities/sales_report.dart';

class SalesReportCsvGenerator {
  const SalesReportCsvGenerator._();

  static Uint8List generate(SalesReport report) {
    final buffer = StringBuffer('\uFEFF');

    void writeRow(List<String> cells) {
      buffer
        ..write(cells.join(','))
        ..write('\r\n');
    }

    writeRow([
      'Sales Date',
      'Transaction Number',
      'Invoice No.',
      'Amount',
    ]);

    for (final transaction in report.transactions) {
      writeRow([
        _text(transaction.transactionDate),
        _text(transaction.transactionNumber),
        _text(transaction.invoiceNumber),
        _amount(transaction.totalAmount),
      ]);
    }

    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  static String _text(String? value) {
    final text = value ?? '';
    final trimmed = text.trimLeft();

    final needsProtection =
        trimmed.startsWith('=') ||
        trimmed.startsWith('+') ||
        trimmed.startsWith('-') ||
        trimmed.startsWith('@') ||
        text.startsWith('\t') ||
        text.startsWith('\r') ||
        text.startsWith('\n');

    final safe = needsProtection ? "'$text" : text;

    return '"${safe.replaceAll('"', '""')}"';
  }

  static String _amount(double value) {
    return value.toStringAsFixed(2);
  }
}
