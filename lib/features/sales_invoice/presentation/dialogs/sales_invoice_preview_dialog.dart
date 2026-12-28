import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../data/services/sales_invoice_pdf_generator.dart';
import '../../domain/entities/sales_invoice.dart';
import '../providers/sales_invoice_provider.dart';

class SalesInvoicePreviewDialog extends ConsumerWidget {
  final String transactionId;

  const SalesInvoicePreviewDialog({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = salesInvoiceProvider(transactionId);
    final state = ref.watch(provider);

    if (state.isLoading) {
      return const AlertDialog(
        title: Text('Sales Invoice'),
        content: SizedBox(
          width: 400,
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return state.when(
      data: (invoice) =>
          _InvoicePdfDialog(key: ValueKey(invoice), invoice: invoice),
      loading: () => const AlertDialog(
        content: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => AlertDialog(
        title: const Text('Sales Invoice'),
        content: const Text(
          'Unable to load the invoice. Check payment status, '
          'permissions and business information.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _InvoicePdfDialog extends StatefulWidget {
  final SalesInvoice invoice;

  const _InvoicePdfDialog({super.key, required this.invoice});

  @override
  State<_InvoicePdfDialog> createState() => _InvoicePdfDialogState();
}

class _InvoicePdfDialogState extends State<_InvoicePdfDialog> {
  late Future<Uint8List> _pdfFuture;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _pdfFuture = SalesInvoicePdfGenerator.generate(widget.invoice);
  }

  void _retry() {
    setState(() {
      _message = null;
      _pdfFuture = SalesInvoicePdfGenerator.generate(widget.invoice);
    });
  }

  Future<void> _print(Uint8List bytes) async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final result = await Printing.layoutPdf(
        name: widget.invoice.fileName,
        format: PdfPageFormat.a5.landscape,
        dynamicLayout: false,
        onLayout: (_) async => bytes,
      );

      if (mounted && !result) {
        setState(() {
          _message = 'Print request cancelled or unavailable.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _message = 'Unable to open the print dialog.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _download(Uint8List bytes) async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final result = await Printing.sharePdf(
        bytes: bytes,
        filename: widget.invoice.fileName,
      );

      if (mounted) {
        setState(() {
          _message = result
              ? 'Download requested. Check your browser downloads.'
              : 'Download cancelled or unavailable.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _message = 'Unable to download the invoice.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _pdfFuture,
      builder: (context, snapshot) {
        final bytes = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;

        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          title: const Text(
            'Sales Invoice Preview',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          content: SizedBox(
            width: 820,
            height: MediaQuery.sizeOf(context).height * 0.68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.invoice.fileName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: snapshot.hasError
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Unable to generate PDF.'),
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: _retry,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : bytes == null
                      ? const Center(child: CircularProgressIndicator())
                      : PdfPreview(
                          build: (_) async => bytes,
                          initialPageFormat: PdfPageFormat.a5.landscape,
                          pdfFileName: widget.invoice.fileName,
                          maxPageWidth: 595,
                          canChangePageFormat: false,
                          canChangeOrientation: false,
                          canDebug: false,
                          allowPrinting: false,
                          allowSharing: false,
                          useActions: false,
                          dynamicLayout: false,
                          onError: (context, error) => const Center(
                            child: Text(
                              'Preview unavailable. You may still '
                              'print or download the PDF.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 8),
                  Text(_message!, style: const TextStyle(fontSize: 12)),
                ],
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            OutlinedButton.icon(
              onPressed: bytes == null || _busy ? null : () => _print(bytes),
              icon: const Icon(Icons.print, size: 18),
              label: const Text('Print'),
            ),
            ElevatedButton.icon(
              onPressed: bytes == null || _busy ? null : () => _download(bytes),
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Download PDF'),
            ),
          ],
        );
      },
    );
  }
}
