import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/sales_transaction.dart';
import '../providers/sales_transaction_provider.dart';

class ResumeSalesTransactionDialog extends ConsumerStatefulWidget {
  const ResumeSalesTransactionDialog({super.key});

  @override
  ConsumerState<ResumeSalesTransactionDialog> createState() =>
      _ResumeSalesTransactionDialogState();
}

class _ResumeSalesTransactionDialogState
    extends ConsumerState<ResumeSalesTransactionDialog> {
  final _searchController = TextEditingController();

  String _query = '';
  String? _loadingId;
  String? _error;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _money(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return '₱$whole.${parts.last}';
  }

  String _date(DateTime date) {
    final local = date.toLocal();

    return '${local.month.toString().padLeft(2, '0')}/'
        '${local.day.toString().padLeft(2, '0')}/${local.year}';
  }

  Future<void> _select(SalesTransaction transaction) async {
    if (_loadingId != null) return;

    setState(() {
      _loadingId = transaction.id;
      _error = null;
    });

    try {
      final provider = salesTransactionDetailsProvider(transaction.id);

      ref.invalidate(provider);

      final details = await ref.read(provider.future);

      if (!mounted) return;

      if (details.transaction.id != transaction.id ||
          !details.transaction.isResumable) {
        ref.invalidate(resumableSalesTransactionsProvider);

        setState(() {
          _error = 'This transaction is no longer available to resume.';
          _loadingId = null;
        });

        return;
      }

      Navigator.of(context).pop(details);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to open transaction. $error';
        _loadingId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(resumableSalesTransactionsProvider);

    final busy = _loadingId != null;

    return AlertDialog(
      title: const Text('Resume Transaction'),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      content: SizedBox(
        width: 760,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              enabled: !busy,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 20),
                hintText: 'Search transaction no. or customer name',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) {
                setState(() => _query = value.trim().toLowerCase());
              },
            ),

            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Color(0xFFDC2626))),
            ],

            const SizedBox(height: 10),

            SizedBox(
              height: 310,
              child: transactions.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),

                error: (error, stackTrace) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load transactions.'),

                      const SizedBox(height: 8),

                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => ref.invalidate(
                                resumableSalesTransactionsProvider,
                              ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),

                data: (items) {
                  final visible =
                      items.where((item) {
                        if (!item.isResumable) return false;

                        return _query.isEmpty ||
                            item.transactionNumber.toLowerCase().contains(
                              _query,
                            ) ||
                            item.customerName.toLowerCase().contains(_query);
                      }).toList()..sort(
                        (a, b) =>
                            b.transactionDate.compareTo(a.transactionDate),
                      );

                  if (visible.isEmpty) {
                    return Center(
                      child: Text(
                        _query.isEmpty
                            ? 'No transactions available to resume.'
                            : 'No matching transactions.',
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, index) => const Divider(height: 1),

                    itemBuilder: (context, index) {
                      final item = visible[index];

                      return ListTile(
                        enabled: !busy,
                        dense: true,

                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),

                        title: Text(
                          '${item.transactionNumber}  •  ${item.customerName}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),

                        subtitle: Text(
                          '${_date(item.transactionDate)}  •  '
                          '${item.totalBales} bale(s)  •  '
                          '${item.transactionStatus}',
                        ),

                        trailing: _loadingId == item.id
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _money(item.totalAmount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2563EB),
                                ),
                              ),

                        onTap: busy ? null : () => _select(item),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
