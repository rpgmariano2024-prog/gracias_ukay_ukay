import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../sales_transaction/presentation/dialogs/cancel_sales_order_dialog.dart';
import '../../../sales_transaction/presentation/providers/sales_transaction_provider.dart';
import '../../domain/entities/sales_history_details.dart';
import '../providers/sales_history_provider.dart';

class SalesHistoryCancelAction extends ConsumerStatefulWidget {
  final String transactionId;

  const SalesHistoryCancelAction({super.key, required this.transactionId});

  @override
  ConsumerState<SalesHistoryCancelAction> createState() =>
      _SalesHistoryCancelActionState();
}

class _SalesHistoryCancelActionState
    extends ConsumerState<SalesHistoryCancelAction> {
  bool _working = false;
  bool _failed = false;
  String? _message;

  // ==================================================
  // OWNER AND ORDER VALIDATION
  // ==================================================

  bool _isSameOwner(String userId) {
    final user = ref.read(authProvider).asData?.value;

    return user != null && user.isActive && user.isOwner && user.id == userId;
  }

  bool _canCancel(SalesHistoryDetails details) {
    final transaction = details.transaction;

    return details.canViewPaymentDetails &&
        transaction.id == widget.transactionId &&
        transaction.paymentStatus == 'UNPAID' &&
        transaction.transactionStatus == 'UNPAID';
  }

  void _setMessage(String message, {bool failed = false}) {
    if (!mounted) return;

    setState(() {
      _message = message;
      _failed = failed;
    });
  }

  // ==================================================
  // CANCEL SALES ORDER
  // ==================================================

  Future<void> _cancelOrder() async {
    final user = ref.read(authProvider).asData?.value;
    final controller = ref.read(salesTransactionControllerProvider.notifier);

    if (user == null ||
        !user.isActive ||
        !user.isOwner ||
        _working ||
        controller.isSubmitting ||
        controller.hasPendingOperation) {
      return;
    }

    final userId = user.id;

    setState(() {
      _working = true;
      _message = null;
    });

    try {
      final details = await ref.refresh(
        salesHistoryDetailsProvider(widget.transactionId).future,
      );

      if (!mounted || !_isSameOwner(userId)) return;

      if (!_canCancel(details)) {
        _setMessage(
          'This order is no longer eligible for cancellation.',
          failed: true,
        );
        return;
      }

      final transaction = details.transaction;

      final input = await showDialog<CancelSalesOrderInput>(
        context: context,
        barrierDismissible: false,
        builder: (_) => CancelSalesOrderDialog(
          transactionNumber: transaction.transactionNumber,
          totalBales: transaction.totalBales,
        ),
      );

      if (!mounted || input == null || !_isSameOwner(userId)) return;

      if (controller.isSubmitting || controller.hasPendingOperation) {
        _setMessage('Resolve the pending sales operation first.', failed: true);
        return;
      }

      final result = await controller.cancelSalesOrder(
        transactionId: transaction.id,
        cancellationReason: input.cancellationReason,
      );

      if (!mounted) return;

      if (result.transactionStatus == 'CANCELLED') {
        _setMessage('${result.transactionNumber} cancelled successfully.');
      } else {
        _setMessage(
          'Unexpected result. Check the transaction status.',
          failed: true,
        );
      }
    } catch (error) {
      _setMessage('Unable to cancel sales order: $error', failed: true);
    } finally {
      if (mounted) {
        setState(() => _working = false);
      }
    }
  }

  // ==================================================
  // RETRY ORIGINAL REQUEST
  // ==================================================

  Future<void> _retryPendingOperation() async {
    final user = ref.read(authProvider).asData?.value;
    final controller = ref.read(salesTransactionControllerProvider.notifier);

    if (user == null ||
        !user.isActive ||
        !user.isOwner ||
        _working ||
        controller.isSubmitting ||
        !controller.hasPendingOperation) {
      return;
    }

    setState(() {
      _working = true;
      _message = null;
    });

    try {
      final result = await controller.retryPendingOperation();

      if (!mounted) return;

      _setMessage('${result.transactionNumber} operation confirmed.');
    } catch (error) {
      _setMessage('Retry unsuccessful: $error', failed: true);
    } finally {
      if (mounted) {
        setState(() => _working = false);
      }
    }
  }

  // ==================================================
  // OWNER-ONLY ACTIONS
  // ==================================================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).asData?.value;

    if (user == null || !user.isActive || !user.isOwner) {
      return const SizedBox.shrink();
    }

    final detailsState = ref.watch(
      salesHistoryDetailsProvider(widget.transactionId),
    );

    final operationState = ref.watch(salesTransactionControllerProvider);

    final controller = ref.read(salesTransactionControllerProvider.notifier);

    final pending = controller.hasPendingOperation;
    final busy =
        _working || operationState.isLoading || controller.isSubmitting;

    final details = detailsState.asData?.value;
    final canCancel =
        !detailsState.isLoading && details != null && _canCancel(details);

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.end,
      children: [
        if (_message != null)
          Tooltip(
            message: _message!,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 250),
              child: Text(
                _message!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: _failed
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF16A34A),
                ),
              ),
            ),
          ),
        if (busy)
          const Text('Processing...')
        else if (pending)
          Tooltip(
            message: 'Retry the original pending operation.',
            child: OutlinedButton(
              onPressed: _retryPendingOperation,
              child: const Text('Retry Pending'),
            ),
          )
        else if (canCancel)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: _cancelOrder,
            child: const Text('Cancel Order'),
          ),
      ],
    );
  }
}
