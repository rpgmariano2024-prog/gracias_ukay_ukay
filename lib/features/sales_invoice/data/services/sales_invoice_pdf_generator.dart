import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/sales_invoice.dart';

class SalesInvoicePdfGenerator {
  const SalesInvoicePdfGenerator._();

  static Future<Uint8List> generate(SalesInvoice invoice) async {
    final document = pw.Document();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5.landscape,
        margin: const pw.EdgeInsets.all(18),
        maxPages: 100,
        header: (context) => _buildHeader(invoice),
        footer: (context) => _buildFooter(context, invoice),
        build: (context) => [
          _buildInformation(invoice),
          pw.SizedBox(height: 6),
          _buildItems(invoice),
          pw.SizedBox(height: 8),
          _buildPaymentSummary(invoice),
        ],
      ),
    );

    return document.save();
  }

  // BUSINESS HEADER

  static pw.Widget _buildHeader(SalesInvoice invoice) {
    final contact = invoice.businessContactNumber?.trim();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(
          invoice.businessName,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          invoice.businessAddress,
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(fontSize: 10),
        ),
        if (contact != null && contact.isNotEmpty)
          pw.Text(
            contact,
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 10),
          ),
        pw.SizedBox(height: 6),
        pw.Text(
          'SALES INVOICE',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Divider(
          color: PdfColors.grey600,
          height: 8,
        ),
        pw.SizedBox(height: 2),
      ],
    );
  }

  // INVOICE AND CUSTOMER INFORMATION

  static pw.Widget _buildInformation(
    SalesInvoice invoice,
  ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment:
                pw.CrossAxisAlignment.start,
            children: [
              _field(
                'Invoice No.',
                invoice.invoiceNumber,
              ),
              _field(
                'Invoice Date',
                invoice.invoiceDate,
              ),
              _field(
                'Transaction No.',
                invoice.transactionNumber,
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment:
                pw.CrossAxisAlignment.start,
            children: [
              _field(
                'Customer',
                invoice.customerName,
              ),
              _field(
                'Contact No.',
                invoice.customerContactNumber ?? '-',
              ),
              _field(
                'Staff',
                invoice.staffName,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _field(
    String label,
    String value,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 78,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  // ORDER ITEMS

  static pw.Widget _buildItems(SalesInvoice invoice) {
    return pw.TableHelper.fromTextArray(
      headers: const [
        'Mat Code',
        'Bale Code',
        'Description',
        'Qty',
        'Unit Price',
        'Subtotal',
      ],
      data: <List<dynamic>>[
        ...invoice.items.map(
          (item) => [
            item.matCode,
            item.baleCode,
            item.description,
            item.quantity.toString(),
            _money(item.unitPrice),
            _money(item.subtotal),
          ],
        ),
        [
          '',
          '',
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'TOTAL BALES',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text(
            invoice.totalBales.toString(),
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          '',
          '',
        ],
      ],
      columnWidths: {
        0: const pw.FlexColumnWidth(1.1),
        1: const pw.FlexColumnWidth(1.2),
        2: const pw.FlexColumnWidth(2.4),
        3: const pw.FlexColumnWidth(0.55),
        4: const pw.FlexColumnWidth(1.4),
        5: const pw.FlexColumnWidth(1.4),
      },
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColors.grey200,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 3,
      ),
      border: pw.TableBorder.all(
        color: PdfColors.grey400,
        width: 0.5,
      ),
      cellAlignments: {
        3: pw.Alignment.center,
        4: pw.Alignment.centerRight,
        5: pw.Alignment.centerRight,
      },
    );
  }

  // PAYMENT SUMMARY

  static pw.Widget _buildPaymentSummary(
    SalesInvoice invoice,
  ) {
    return pw.Container(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            crossAxisAlignment:
                pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  children: [
                    _summaryLine(
                      'Payment Method',
                      invoice.paymentMethod,
                    ),
                    _summaryLine(
                      'Payment Status',
                      invoice.paymentStatus,
                      bold: true,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 28),
              pw.Expanded(
                child: pw.Column(
                  children: [
                    _summaryLine(
                      'TOTAL AMOUNT',
                      _money(invoice.totalAmount),
                      bold: true,
                    ),
                    if (invoice.isCash) ...[
                      _summaryLine(
                        'Cash Received',
                        _money(invoice.cashReceived),
                      ),
                      pw.Divider(
                        color: PdfColors.grey600,
                        height: 6,
                      ),
                      _summaryLine(
                        'CHANGE',
                        _money(invoice.changeAmount),
                        bold: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 7),
          pw.Center(
            child: pw.Text(
              'Thank you for your purchase!',
              style: const pw.TextStyle(
                fontSize: 9,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _summaryLine(
    String label,
    String value, {
    bool bold = false,
  }) {
    final style = pw.TextStyle(
      fontSize: bold ? 10 : 9,
      fontWeight: bold
          ? pw.FontWeight.bold
          : pw.FontWeight.normal,
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(
        vertical: 2,
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: style,
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Text(
            value,
            style: style,
          ),
        ],
      ),
    );
  }

  // FOOTER

  static pw.Widget _buildFooter(
    pw.Context context,
    SalesInvoice invoice,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Divider(
          color: PdfColors.grey600,
          height: 8,
        ),
        pw.Text(
          'FOR MONITORING PURPOSES ONLY',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment:
              pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              invoice.invoiceNumber,
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ],
        ),
      ],
    );
  }

  // MONEY FORMAT

  static String _money(double? amount) {
    if (amount == null) return '-';

    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return 'PHP $whole.${parts.last}';
  }
}