import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/providers/permission_provider.dart';
import '../dialogs/sales_invoice_preview_dialog.dart';

class SalesInvoiceAction extends ConsumerWidget {
  final String? transactionId;
  final String? invoiceNumber;
  final String? paymentStatus;
  final String? transactionStatus;
  final bool enabled;

  const SalesInvoiceAction({
    super.key,
    required this.transactionId,
    required this.invoiceNumber,
    required this.paymentStatus,
    required this.transactionStatus,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;

    if (user == null || !user.isActive || user.isOwner) {
      return const SizedBox.shrink();
    }

    final id = transactionId;
    final number = invoiceNumber;

    if (id == null ||
        number == null ||
        number.trim().isEmpty ||
        paymentStatus != 'PAID' ||
        (transactionStatus != 'FOR RELEASE' &&
            transactionStatus != 'RELEASED')) {
      return const SizedBox.shrink();
    }

    final permissionState = ref.watch(permissionProvider);
    final permissions = permissionState.asData?.value;

    if (permissionState.isLoading ||
        permissions == null ||
        (!permissions.contains('RECORD_PAYMENT') &&
            !permissions.contains('CONFIRM_RELEASE'))) {
      return const SizedBox.shrink();
    }

    return OutlinedButton.icon(
      onPressed: enabled
          ? () => showDialog<void>(
              context: context,
              builder: (context) =>
                  SalesInvoicePreviewDialog(transactionId: id),
            )
          : null,
      icon: const Icon(Icons.receipt_long_outlined, size: 18),
      label: const Text('Sales Invoice'),
    );
  }
}
