import 'dart:convert';
import 'dart:typed_data';

import '../../domain/entities/sold_item_report.dart';

class SoldItemReportCsvGenerator {
  const SoldItemReportCsvGenerator._();

  static Uint8List generate(SoldItemReport report) {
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
      'Mat Code',
      'Bale Code',
      'Item Product Name',
      'QTY',
      'SRP',
    ]);

    for (final item in report.items) {
      writeRow([
        _text(item.transactionDate),
        _text(item.transactionNumber),
        _text(item.invoiceNumber),
        _text(item.matCode),
        _text(item.baleCode),
        _text(item.description),
        item.quantity.toString(),
        item.unitPrice.toStringAsFixed(2),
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
}
