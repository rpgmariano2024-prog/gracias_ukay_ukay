import 'package:material_ui/material_ui.dart';

class RecordPaymentInput {
  final String paymentMethod;
  final double? cashReceived;
  final String? referenceNumber;

  const RecordPaymentInput({
    required this.paymentMethod,
    this.cashReceived,
    this.referenceNumber,
  });
}

class RecordPaymentDialog extends StatefulWidget {
  final String transactionNumber;
  final double totalAmount;

  const RecordPaymentDialog({
    super.key,
    required this.transactionNumber,
    required this.totalAmount,
  });

  @override
  State<RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();

  final _cashController = TextEditingController();
  final _referenceController = TextEditingController();

  static const _methods = ['CASH', 'GCASH', 'MAYA', 'BANK TRANSFER'];

  String _method = 'CASH';

  bool get _isCash => _method == 'CASH';

  double? get _cashAmount {
    final value = _cashController.text.trim();

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
      return null;
    }

    final amount = double.tryParse(value);

    if (amount == null || !amount.isFinite) {
      return null;
    }

    return amount;
  }

  @override
  void dispose() {
    _cashController.dispose();
    _referenceController.dispose();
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

  String? _validateCash(String? value) {
    final amount = _cashAmount;

    if (amount == null) {
      return 'Enter a valid amount (up to 2 decimal places).';
    }

    if (amount < widget.totalAmount) {
      return 'Cash received must cover the full amount.';
    }

    return null;
  }

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      RecordPaymentInput(
        paymentMethod: _method,
        cashReceived: _isCash ? _cashAmount : null,
        referenceNumber: _isCash ? null : _referenceController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cash = _cashAmount;

    final change = cash != null && cash >= widget.totalAmount
        ? cash - widget.totalAmount
        : 0.0;

    return AlertDialog(
      title: const Text('Record Payment'),

      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),

      content: SizedBox(
        width: 420,

        child: SingleChildScrollView(
          child: Form(
            key: _formKey,

            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  widget.transactionNumber,
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),

                const SizedBox(height: 4),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text('Total Amount Due'),

                      Text(
                        _money(widget.totalAmount),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Payment Method',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),

                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _method,
                      isExpanded: true,
                      isDense: true,

                      items: _methods
                          .map(
                            (method) => DropdownMenuItem<String>(
                              value: method,
                              child: Text(method),
                            ),
                          )
                          .toList(),

                      onChanged: (method) {
                        if (method == null || method == _method) {
                          return;
                        }

                        setState(() {
                          _method = method;
                          _cashController.clear();
                          _referenceController.clear();
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                if (_isCash) ...[
                  TextFormField(
                    key: const ValueKey('cash'),
                    controller: _cashController,

                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),

                    decoration: const InputDecoration(
                      labelText: 'Cash Received *',
                      prefixText: '₱ ',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),

                    validator: _validateCash,

                    onChanged: (_) => setState(() {}),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Text('Change'),

                      const Spacer(),

                      Text(
                        _money(change),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ] else ...[
                  TextFormField(
                    key: const ValueKey('reference'),
                    controller: _referenceController,

                    decoration: const InputDecoration(
                      labelText: 'Reference Number *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),

                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Reference number is required.'
                        : null,
                  ),
                ],

                const SizedBox(height: 12),

                const Text(
                  'Record only after the full payment has been received.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: widget.totalAmount.isFinite && widget.totalAmount >= 0
              ? _confirm
              : null,
          child: const Text('Confirm Payment'),
        ),
      ],
    );
  }
}
