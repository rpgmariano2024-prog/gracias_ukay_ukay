import 'package:material_ui/material_ui.dart';

// ==================================================
// CONFIRM SALES RELEASE INPUT
// ==================================================

class ConfirmSalesReleaseInput {
  final String deliveryMethod;
  final String receiverName;
  final DateTime dateReleased;

  const ConfirmSalesReleaseInput({
    required this.deliveryMethod,
    required this.receiverName,
    required this.dateReleased,
  });
}

// ==================================================
// CONFIRM SALES RELEASE DIALOG
// ==================================================

class ConfirmSalesReleaseDialog extends StatefulWidget {
  final String transactionNumber;
  final DateTime? transactionDate;

  const ConfirmSalesReleaseDialog({
    super.key,
    required this.transactionNumber,
    this.transactionDate,
  });

  @override
  State<ConfirmSalesReleaseDialog> createState() =>
      _ConfirmSalesReleaseDialogState();
}

// ==================================================
// DIALOG STATE
// ==================================================

class _ConfirmSalesReleaseDialogState extends State<ConfirmSalesReleaseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _receiverController = TextEditingController();

  static const _methods = ['Own Rider', 'Own Delivery', 'Pick Up', 'Lalamove'];

  String? _deliveryMethod;

  late DateTime _dateReleased;

  // ==================================================
  // DATE HELPERS
  // ==================================================

  DateTime _dateOnly(DateTime date) {
    final local = date.toLocal();

    return DateTime(local.year, local.month, local.day);
  }

  DateTime get _today => _dateOnly(DateTime.now());

  DateTime get _firstDate {
    final start = widget.transactionDate;

    if (start == null) return _today;

    final date = _dateOnly(start);

    return date.isAfter(_today) ? _today : date;
  }

  // ==================================================
  // INITIALIZATION
  // ==================================================

  @override
  void initState() {
    super.initState();

    _dateReleased = _today;
  }

  @override
  void dispose() {
    _receiverController.dispose();

    super.dispose();
  }

  // ==================================================
  // FORMAT DATE
  // ==================================================

  String _formatDate(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}/${date.year}';
  }

  // ==================================================
  // SELECT RELEASE DATE
  // ==================================================

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dateReleased,
      firstDate: _firstDate,
      lastDate: _today,
    );

    if (!mounted || selected == null) return;

    setState(() {
      _dateReleased = selected;
    });
  }

  // ==================================================
  // CONFIRM RELEASE INPUT
  // ==================================================

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;

    final method = _deliveryMethod;

    if (method == null || !_methods.contains(method)) {
      return;
    }

    Navigator.of(context).pop(
      ConfirmSalesReleaseInput(
        deliveryMethod: method,
        receiverName: _receiverController.text.trim(),
        dateReleased: _dateReleased,
      ),
    );
  }

  // ==================================================
  // MAIN DIALOG
  // ==================================================

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirm Release'),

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
                // TRANSACTION NUMBER

                Text(
                  widget.transactionNumber,
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),

                const SizedBox(height: 12),

                // DELIVERY METHOD
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Delivery Method *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),

                  isExpanded: true,

                  items: _methods.map((method) {
                    return DropdownMenuItem<String>(
                      value: method,
                      child: Text(method),
                    );
                  }).toList(),

                  onChanged: (value) {
                    setState(() {
                      _deliveryMethod = value;
                    });
                  },

                  validator: (value) {
                    if (value == null) {
                      return 'Select a delivery method.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // RECEIVER / RIDER NAME
                TextFormField(
                  controller: _receiverController,

                  textCapitalization: TextCapitalization.words,

                  decoration: InputDecoration(
                    labelText: _deliveryMethod == 'Pick Up'
                        ? 'Receiver Name *'
                        : 'Receiver / Rider Name *',

                    border: const OutlineInputBorder(),

                    isDense: true,
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Receiver / rider name is required.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // DATE RELEASED
                InkWell(
                  onTap: _selectDate,

                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date Released *',
                      border: OutlineInputBorder(),

                      suffixIcon: Icon(Icons.calendar_today, size: 18),

                      isDense: true,
                    ),

                    child: Text(_formatDate(_dateReleased)),
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Confirm only after all bales in this order '
                  'have been physically released.',

                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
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

          child: const Text('Cancel'),
        ),

        FilledButton(onPressed: _confirm, child: const Text('Confirm Release')),
      ],
    );
  }
}
