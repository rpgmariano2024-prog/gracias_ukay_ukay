import 'package:material_ui/material_ui.dart';

// ==================================================
// CANCEL SALES ORDER INPUT
// ==================================================

class CancelSalesOrderInput {
  final String? cancellationReason;

  const CancelSalesOrderInput({this.cancellationReason});
}

// ==================================================
// CANCEL SALES ORDER DIALOG
// ==================================================

class CancelSalesOrderDialog extends StatefulWidget {
  final String transactionNumber;
  final int totalBales;

  const CancelSalesOrderDialog({
    super.key,
    required this.transactionNumber,
    required this.totalBales,
  });

  @override
  State<CancelSalesOrderDialog> createState() => _CancelSalesOrderDialogState();
}

// ==================================================
// DIALOG STATE
// ==================================================

class _CancelSalesOrderDialogState extends State<CancelSalesOrderDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();

    super.dispose();
  }

  // ==================================================
  // CONFIRM CANCELLATION
  // ==================================================

  void _confirm() {
    final reason = _reasonController.text.trim();

    Navigator.of(context).pop(
      CancelSalesOrderInput(cancellationReason: reason.isEmpty ? null : reason),
    );
  }

  // ==================================================
  // MAIN DIALOG
  // ==================================================

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cancel Sales Order'),

      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),

      content: SizedBox(
        width: 420,

        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                widget.transactionNumber,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              Text('Total Bales: ${widget.totalBales}'),

              const SizedBox(height: 12),

              const Text(
                'This will cancel the unpaid sales order. '
                'Inventory restoration is handled by the database.',

                style: TextStyle(color: Color(0xFFDC2626)),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _reasonController,
                maxLines: 3,

                decoration: const InputDecoration(
                  labelText: 'Cancellation Reason (Optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ),

      // ==================================================
      // ACTION BUTTONS
      // ==================================================
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },

          child: const Text('Back'),
        ),

        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
          ),

          onPressed: _confirm,

          child: const Text('Confirm Cancellation'),
        ),
      ],
    );
  }
}
