import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../domain/entities/sales_bale.dart';
import '../../domain/entities/sales_transaction.dart';
import '../dialogs/cancel_sales_order_dialog.dart';
import '../dialogs/record_payment_dialog.dart';
import '../dialogs/resume_sales_transaction_dialog.dart';
import '../dialogs/search_sales_bale_dialog.dart';
import '../providers/sales_transaction_provider.dart';
import '../dialogs/confirm_sales_release_dialog.dart';
import '../../../sales_invoice/presentation/widgets/sales_invoice_action.dart';

class SalesTransactionScreen extends ConsumerStatefulWidget {
  final bool canCreateTransaction;
  final bool canResumeTransaction;
  final bool canRecordPayment;
  final bool canConfirmRelease;

  const SalesTransactionScreen({
    super.key,
    this.canCreateTransaction = false,
    this.canResumeTransaction = false,
    this.canRecordPayment = false,
    this.canConfirmRelease = false,
  });

  @override
  ConsumerState<SalesTransactionScreen> createState() =>
      _SalesTransactionScreenState();
}

class _SalesTransactionScreenState extends ConsumerState<SalesTransactionScreen>
    with WidgetsBindingObserver {
  final _customerController = TextEditingController();
  final _contactController = TextEditingController();

  final List<SalesBale> _selectedBales = [];

  SalesOperationResult? _savedTransaction;
  SalesTransactionDetails? _details;

  DateTime? _orderDate;
  late DateTime _philippineToday;
  Timer? _dateTimer;

  String? _orderStaff;
  String? _pendingAction;
  String? _pendingTransactionId;

  bool _saving = false;
  bool _knownOrder = true;

  double get _totalAmount => _selectedBales.fold<double>(
    0,
    (total, bale) => total + bale.sellingPrice,
  );

  bool get _hasChanges =>
      _customerController.text.trim().isNotEmpty ||
      _contactController.text.trim().isNotEmpty ||
      _selectedBales.isNotEmpty;

  bool get _hasPendingOperation =>
      ref.read(salesTransactionControllerProvider.notifier).hasPendingOperation;

  bool get _canRecordPayment {
    final transaction = _savedTransaction;

    return widget.canRecordPayment &&
        _knownOrder &&
        transaction != null &&
        transaction.transactionStatus == 'UNPAID' &&
        transaction.paymentStatus == 'UNPAID' &&
        (_details?.canRecordPayment ?? true);
  }

  bool get _canConfirmRelease {
    final transaction = _savedTransaction;

    return widget.canConfirmRelease &&
        _knownOrder &&
        transaction != null &&
        transaction.paymentStatus == 'PAID' &&
        transaction.transactionStatus == 'FOR RELEASE' &&
        (_details?.canConfirmRelease ?? true);
  }

  bool get _canCancelSalesOrder {
    final user = ref.read(authProvider).asData?.value;
    final transaction = _savedTransaction;

    return user != null &&
        user.isActive &&
        user.isOwner &&
        _knownOrder &&
        transaction != null &&
        transaction.paymentStatus == 'UNPAID' &&
        transaction.transactionStatus == 'UNPAID';
  }

  @override
  void initState() {
    super.initState();

    _philippineToday = _currentPhilippineDate();

    WidgetsBinding.instance.addObserver(this);

    _dateTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refreshPhilippineDate(),
    );
  }

  DateTime _currentPhilippineDate() {
    final phNow = DateTime.now().toUtc().add(const Duration(hours: 8));

    return DateTime.utc(phNow.year, phNow.month, phNow.day);
  }

  void _refreshPhilippineDate() {
    if (!mounted) return;

    final today = _currentPhilippineDate();

    if (today != _philippineToday) {
      setState(() => _philippineToday = today);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPhilippineDate();
    }
  }

  @override
  void dispose() {
    _dateTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    _customerController.dispose();
    _contactController.dispose();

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

  String _formatDate(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}/${date.year}';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ==================================================
  // TRANSACTION RESULT
  // ==================================================

  SalesOperationResult _toResult(SalesTransaction transaction) {
    return SalesOperationResult(
      transactionId: transaction.id,
      transactionNumber: transaction.transactionNumber,
      totalBales: transaction.totalBales,
      totalAmount: transaction.totalAmount,
      paymentStatus: transaction.paymentStatus,
      transactionStatus: transaction.transactionStatus,
      invoiceNumber: transaction.invoiceNumber,
      transactionDate: transaction.transactionDate,
    );
  }

  void _applyDetails(SalesTransactionDetails details) {
    final transaction = details.transaction;

    _details = details;
    _savedTransaction = _toResult(transaction);

    _selectedBales.clear();

    _customerController.text = transaction.customerName;
    _contactController.text = transaction.contactNumber ?? '';

    _orderDate = transaction.transactionDate;
    _orderStaff = transaction.createdByName;

    _knownOrder = true;
  }

  void _clearOrder() {
    _customerController.clear();
    _contactController.clear();
    _selectedBales.clear();

    _savedTransaction = null;
    _details = null;

    _orderDate = null;
    _philippineToday = _currentPhilippineDate();
    _orderStaff = null;

    _knownOrder = true;
  }

  // ==================================================
  // REFRESH SAVED TRANSACTION
  // ==================================================

  Future<bool> _refreshDetails(String transactionId) async {
    if (!widget.canResumeTransaction) return true;

    final userId = ref.read(authProvider).asData?.value?.id;

    try {
      final provider = salesTransactionDetailsProvider(transactionId);

      ref.invalidate(provider);

      final details = await ref.read(provider.future);

      if (!mounted ||
          _savedTransaction?.transactionId != transactionId ||
          details.transaction.id != transactionId ||
          userId == null ||
          ref.read(authProvider).asData?.value?.id != userId) {
        return false;
      }

      setState(() => _applyDetails(details));

      return true;
    } catch (_) {
      _showMessage('Saved details could not be refreshed. Please try again.');

      return false;
    }
  }

  // ==================================================
  // DISCARD UNSAVED ORDER
  // ==================================================

  Future<bool> _confirmDiscard() async {
    if (_savedTransaction != null || !_hasChanges) {
      return true;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard Unsaved Order?'),
        content: const Text('Discard the current unsaved sales order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  // ==================================================
  // SEARCH AND SELECT BALE
  // ==================================================

  Future<void> _searchItem() async {
    if (_saving ||
        _savedTransaction != null ||
        !widget.canCreateTransaction ||
        _hasPendingOperation) {
      return;
    }

    final selected = await showDialog<SalesBale>(
      context: context,
      builder: (context) => SearchSalesBaleDialog(
        selectedBaleIds: _selectedBales.map((bale) => bale.id).toSet(),
      ),
    );

    if (!mounted ||
        selected == null ||
        _saving ||
        _savedTransaction != null ||
        _hasPendingOperation ||
        !widget.canCreateTransaction) {
      return;
    }

    if (_selectedBales.any((bale) => bale.id == selected.id)) {
      return;
    }

    setState(() {
      _selectedBales.add(selected);
    });
  }

  // ==================================================
  // REMOVE ITEM
  // ==================================================

  void _removeItem(String baleId) {
    if (_saving ||
        _savedTransaction != null ||
        _hasPendingOperation ||
        !widget.canCreateTransaction) {
      return;
    }

    setState(() {
      _selectedBales.removeWhere((bale) => bale.id == baleId);
    });
  }

  // ==================================================
  // NEW TRANSACTION
  // ==================================================

  Future<void> _newTransaction() async {
    if (_saving || !widget.canCreateTransaction || _hasPendingOperation) {
      return;
    }

    if (!await _confirmDiscard() || !mounted || _hasPendingOperation) {
      return;
    }

    setState(_clearOrder);

    ref.invalidate(availableSalesBalesProvider);
  }

  // ==================================================
  // RESUME TRANSACTION
  // ==================================================

  Future<void> _resumeTransaction() async {
    if (_saving || !widget.canResumeTransaction || _hasPendingOperation) {
      return;
    }

    if (!await _confirmDiscard() || !mounted || _hasPendingOperation) {
      return;
    }

    setState(() => _saving = true);

    final userId = ref.read(authProvider).asData?.value?.id;

    try {
      ref.invalidate(resumableSalesTransactionsProvider);

      final details = await showDialog<SalesTransactionDetails>(
        context: context,
        barrierDismissible: false,
        builder: (context) => const ResumeSalesTransactionDialog(),
      );

      if (!mounted || details == null) return;

      if (_hasPendingOperation ||
          !widget.canResumeTransaction ||
          userId == null ||
          ref.read(authProvider).asData?.value?.id != userId) {
        return;
      }

      setState(() => _applyDetails(details));

      _showMessage('${details.transaction.transactionNumber} opened.');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ==================================================
  // VERIFY AVAILABILITY AND SELLING PRICE
  // ==================================================

  Future<bool> _verifySelectedBales() async {
    ref.invalidate(availableSalesBalesProvider);

    final available = await ref.read(availableSalesBalesProvider.future);

    final byId = {for (final bale in available) bale.id: bale};

    for (final selected in _selectedBales) {
      final current = byId[selected.id];

      if (current == null) {
        _showMessage(
          '${selected.baleCode} is no longer available. '
          'Remove it and select again.',
        );

        return false;
      }

      if ((selected.sellingPrice * 100).round() !=
          (current.sellingPrice * 100).round()) {
        _showMessage(
          'Price changed for ${selected.baleCode}. '
          'Remove it and select again.',
        );

        return false;
      }
    }

    return true;
  }

  // ==================================================
  // SAVE UNPAID SALES ORDER
  // ==================================================

  Future<void> _saveSalesOrder() async {
    if (_saving ||
        _savedTransaction != null ||
        _hasPendingOperation ||
        !widget.canCreateTransaction) {
      return;
    }

    final customerName = _customerController.text.trim();

    final contactNumber = _contactController.text.trim();

    if (customerName.isEmpty) {
      _showMessage('Customer name is required.');
      return;
    }

    if (_selectedBales.isEmpty) {
      _showMessage('Select at least one bale.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Sales Order'),
        content: Text(
          'Save this sales order as UNPAID?\n\n'
          'Customer: $customerName\n'
          'Total Bales: ${_selectedBales.length}\n'
          'Total Amount: ${_money(_totalAmount)}\n\n'
          'Selected bales will no longer be available '
          'for another sales order.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm Save'),
          ),
        ],
      ),
    );

    if (confirmed != true ||
        !mounted ||
        _saving ||
        _hasPendingOperation ||
        !widget.canCreateTransaction) {
      return;
    }

    setState(() => _saving = true);

    final user = ref.read(authProvider).asData?.value;

    final quotedTotal = _totalAmount;

    try {
      if (!await _verifySelectedBales() || !mounted) {
        return;
      }

      if (user == null || ref.read(authProvider).asData?.value?.id != user.id) {
        _showMessage('User session has changed.');
        return;
      }

      _pendingAction = 'create';
      _pendingTransactionId = null;

      _orderDate = null;
      _orderStaff = user.fullName;

      final result = await ref
          .read(salesTransactionControllerProvider.notifier)
          .createSalesOrder(
            customerName: customerName,
            contactNumber: contactNumber.isEmpty ? null : contactNumber,
            baleIds: _selectedBales.map((bale) => bale.id).toList(),
          );

      if (!mounted) return;

      setState(() {
        _savedTransaction = result;
        _orderDate = result.transactionDate;
      });

      await _refreshDetails(result.transactionId);

      if (!mounted) return;

      if ((result.totalAmount * 100).round() != (quotedTotal * 100).round()) {
        _showMessage(
          'Saved total changed to ${_money(result.totalAmount)}. '
          'Review the saved order before recording payment.',
        );
      } else {
        _showMessage('${result.transactionNumber} saved successfully.');
      }
    } catch (error) {
      _showMessage('Unable to complete sales order: $error');
    } finally {
      if (mounted) {
        if (!_hasPendingOperation) {
          _pendingAction = null;
          _pendingTransactionId = null;
        }

        setState(() => _saving = false);
      }
    }
  }

  // ==================================================
  // RECORD PAYMENT
  // ==================================================

  Future<void> _recordPayment() async {
    final transaction = _savedTransaction;

    if (transaction == null ||
        _saving ||
        _hasPendingOperation ||
        !_canRecordPayment) {
      return;
    }

    setState(() => _saving = true);

    final userId = ref.read(authProvider).asData?.value?.id;

    try {
      final refreshed = await _refreshDetails(transaction.transactionId);

      if (!mounted ||
          !refreshed ||
          !_canRecordPayment ||
          _hasPendingOperation) {
        return;
      }

      final current = _savedTransaction!;

      final input = await showDialog<RecordPaymentInput>(
        context: context,
        barrierDismissible: false,
        builder: (context) => RecordPaymentDialog(
          transactionNumber: current.transactionNumber,
          totalAmount: current.totalAmount,
        ),
      );

      if (!mounted || input == null) return;

      if (!_canRecordPayment ||
          _hasPendingOperation ||
          userId == null ||
          ref.read(authProvider).asData?.value?.id != userId ||
          _savedTransaction?.transactionId != current.transactionId) {
        return;
      }

      _pendingAction = 'payment';

      _pendingTransactionId = current.transactionId;

      final result = await ref
          .read(salesTransactionControllerProvider.notifier)
          .recordSalesPayment(
            transactionId: current.transactionId,
            paymentMethod: input.paymentMethod,
            cashReceived: input.cashReceived,
            referenceNumber: input.referenceNumber,
          );

      if (!mounted) return;

      setState(() {
        _savedTransaction = result;
      });

      await _refreshDetails(result.transactionId);

      _showMessage('${result.transactionNumber} payment recorded.');
    } catch (error) {
      _showMessage('Unable to confirm payment: $error');
    } finally {
      if (mounted) {
        if (!_hasPendingOperation) {
          _pendingAction = null;
          _pendingTransactionId = null;
        }

        setState(() => _saving = false);
      }
    }
  }

  // ==================================================
  // CONFIRM RELEASE
  // ==================================================

  Future<void> _confirmRelease() async {
    final transaction = _savedTransaction;

    if (transaction == null ||
        _saving ||
        _hasPendingOperation ||
        !_canConfirmRelease) {
      return;
    }

    setState(() {
      _saving = true;
    });

    final userId = ref.read(authProvider).asData?.value?.id;

    try {
      final refreshed = await _refreshDetails(transaction.transactionId);

      if (!mounted ||
          !refreshed ||
          !_canConfirmRelease ||
          _hasPendingOperation ||
          userId == null ||
          ref.read(authProvider).asData?.value?.id != userId) {
        return;
      }

      final current = _savedTransaction!;

      final input = await showDialog<ConfirmSalesReleaseInput>(
        context: context,
        barrierDismissible: false,
        builder: (context) => ConfirmSalesReleaseDialog(
          transactionNumber: current.transactionNumber,
          transactionDate: _orderDate,
        ),
      );

      if (!mounted || input == null) return;

      if (!_canConfirmRelease ||
          _hasPendingOperation ||
          ref.read(authProvider).asData?.value?.id != userId ||
          _savedTransaction?.transactionId != current.transactionId) {
        return;
      }

      _pendingAction = 'release';

      _pendingTransactionId = current.transactionId;

      final result = await ref
          .read(salesTransactionControllerProvider.notifier)
          .confirmSalesRelease(
            transactionId: current.transactionId,
            deliveryMethod: input.deliveryMethod,
            receiverName: input.receiverName,
            dateReleased: input.dateReleased,
          );

      if (!mounted) return;

      setState(() {
        _savedTransaction = _retainReleaseInvoice(result);
      });

      _showMessage('${result.transactionNumber} released successfully.');
    } catch (error) {
      _showMessage('Unable to confirm release: $error');
    } finally {
      if (mounted) {
        if (!_hasPendingOperation) {
          _pendingAction = null;
          _pendingTransactionId = null;
        }

        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ==================================================
  // PRESERVE EXISTING SALES INVOICE
  // ==================================================

  SalesOperationResult _retainReleaseInvoice(SalesOperationResult result) {
    final previous = _savedTransaction;

    if (result.transactionStatus != 'RELEASED' ||
        result.invoiceNumber != null ||
        previous == null ||
        previous.transactionId != result.transactionId) {
      return result;
    }

    return SalesOperationResult(
      transactionId: result.transactionId,
      transactionNumber: result.transactionNumber,
      totalBales: result.totalBales,
      totalAmount: result.totalAmount,
      paymentStatus: result.paymentStatus,
      transactionStatus: result.transactionStatus,
      invoiceNumber: previous.invoiceNumber,
      transactionDate: result.transactionDate ?? previous.transactionDate,
    );
  }

  // ==================================================
  // CANCEL SALES ORDER - OWNER ONLY
  // ==================================================

  Future<void> _cancelSalesOrder() async {
    final transaction = _savedTransaction;

    if (transaction == null ||
        _saving ||
        _hasPendingOperation ||
        !_canCancelSalesOrder) {
      return;
    }

    setState(() {
      _saving = true;
    });

    final userId = ref.read(authProvider).asData?.value?.id;

    try {
      final refreshed = await _refreshDetails(transaction.transactionId);

      if (!mounted ||
          !refreshed ||
          !_canCancelSalesOrder ||
          _hasPendingOperation ||
          userId == null ||
          ref.read(authProvider).asData?.value?.id != userId) {
        return;
      }

      final current = _savedTransaction!;

      final input = await showDialog<CancelSalesOrderInput>(
        context: context,
        barrierDismissible: false,
        builder: (context) => CancelSalesOrderDialog(
          transactionNumber: current.transactionNumber,
          totalBales: current.totalBales,
        ),
      );

      if (!mounted || input == null) return;

      if (!_canCancelSalesOrder ||
          _hasPendingOperation ||
          ref.read(authProvider).asData?.value?.id != userId ||
          _savedTransaction?.transactionId != current.transactionId) {
        return;
      }

      _pendingAction = 'cancel';

      _pendingTransactionId = current.transactionId;

      final result = await ref
          .read(salesTransactionControllerProvider.notifier)
          .cancelSalesOrder(
            transactionId: current.transactionId,
            cancellationReason: input.cancellationReason,
          );

      if (!mounted) return;

      setState(() {
        _savedTransaction = result;
      });

      _showMessage('${result.transactionNumber} cancelled successfully.');
    } catch (error) {
      _showMessage('Unable to cancel sales order: $error');
    } finally {
      if (mounted) {
        if (!_hasPendingOperation) {
          _pendingAction = null;
          _pendingTransactionId = null;
        }

        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ==================================================
  // RETRY PENDING OPERATION
  // ==================================================

  Future<void> _retryPendingOperation() async {
    if (_saving || !_hasPendingOperation) return;

    setState(() {
      _saving = true;
    });

    try {
      final result = await ref
          .read(salesTransactionControllerProvider.notifier)
          .retryPendingOperation();

      if (!mounted) return;

      final sameOrder =
          _savedTransaction?.transactionId == result.transactionId;

      final localCreate = _pendingAction == 'create';

      final localPayment =
          _pendingAction == 'payment' &&
          _pendingTransactionId == result.transactionId;

      final localRelease =
          _pendingAction == 'release' &&
          _pendingTransactionId == result.transactionId;

      final localCancel =
          _pendingAction == 'cancel' &&
          _pendingTransactionId == result.transactionId;

      setState(() {
        if (!sameOrder &&
            !localCreate &&
            !localPayment &&
            !localRelease &&
            !localCancel) {
          _clearOrder();

          _knownOrder = false;
        }

        _savedTransaction = _retainReleaseInvoice(result);

        if (result.transactionDate != null) {
          _orderDate = result.transactionDate;
        }
      });

      if (result.transactionStatus != 'RELEASED' &&
          result.transactionStatus != 'CANCELLED') {
        await _refreshDetails(result.transactionId);
      }

      _showMessage('${result.transactionNumber} operation confirmed.');
    } catch (error) {
      _showMessage('Retry unsuccessful: $error');
    } finally {
      if (mounted) {
        if (!_hasPendingOperation) {
          _pendingAction = null;
          _pendingTransactionId = null;
        }

        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ==================================================
  // MAIN SCREEN
  // ==================================================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).asData?.value;

    final operationState = ref.watch(salesTransactionControllerProvider);

    final busy = _saving || operationState.isLoading;

    final pending = _hasPendingOperation;

    if (user == null ||
        !user.isActive ||
        (!widget.canCreateTransaction && !widget.canResumeTransaction)) {
      return const Center(
        child: Text('You do not have access to Sales Transaction.'),
      );
    }

    final locked =
        busy ||
        pending ||
        _savedTransaction != null ||
        !widget.canCreateTransaction;

    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pending) _buildPendingBanner(busy),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildOrderInformation(
                    staffName: user.fullName,
                    locked: locked,
                    canResume: !busy && !pending && widget.canResumeTransaction,
                  ),

                  const SizedBox(height: 4),

                  _buildOrderItems(locked),

                  const SizedBox(height: 4),

                  _buildPaymentInformation(),

                  const SizedBox(height: 4),

                  _buildActions(busy: busy, locked: locked, pending: pending),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // PENDING OPERATION BANNER
  // ==================================================

  Widget _buildPendingBanner(bool busy) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        border: Border.all(color: const Color(0xFFF59E0B)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Color(0xFFD97706)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'A sales operation needs resolution. '
              'Retry uses the original request.',
            ),
          ),
          OutlinedButton(
            onPressed: busy ? null : _retryPendingOperation,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // CARD CONTAINER
  // ==================================================

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1E293B),
      ),
    );
  }

  Widget _displayField(String label, String value) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        isDense: true,
      ),
      child: Text(value, style: const TextStyle(fontSize: 13)),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    );
  }

  // ==================================================
  // SALES ORDER INFORMATION
  // ==================================================

  Widget _buildOrderInformation({
    required String staffName,
    required bool locked,
    required bool canResume,
  }) {
    final date = _savedTransaction == null
        ? _formatDate(_currentPhilippineDate())
        : _orderDate == null
        ? '—'
        : _formatDate(_orderDate!);

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _sectionTitle('Sales Order Information')),

              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  textStyle: const TextStyle(fontSize: 12),
                ),
                onPressed: canResume ? _resumeTransaction : null,
                icon: const Icon(Icons.history, size: 16),
                label: const Text('Resume Transaction'),
              ),
            ],
          ),

          const SizedBox(height: 4),

          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              SizedBox(
                width: 230,
                child: _displayField(
                  'Transaction No.',
                  _savedTransaction?.transactionNumber ?? 'Auto-generated',
                ),
              ),

              SizedBox(width: 125, child: _displayField('Date', date)),

              SizedBox(
                width: 190,
                child: _displayField(
                  'Staff Name',
                  _knownOrder ? (_orderStaff ?? staffName) : '—',
                ),
              ),

              SizedBox(
                width: 250,
                child: TextField(
                  controller: _customerController,
                  readOnly: locked,
                  style: const TextStyle(fontSize: 13),
                  decoration: _inputDecoration('Customer Name *'),
                ),
              ),

              SizedBox(
                width: 190,
                child: TextField(
                  controller: _contactController,
                  readOnly: locked,
                  style: const TextStyle(fontSize: 13),
                  keyboardType: TextInputType.phone,
                  decoration: _inputDecoration('Contact Number (Optional)'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================================================
  // ORDER ITEMS
  // ==================================================

  List<_OrderLine> get _orderLines {
    final details = _details;

    if (details != null) {
      return details.items.map((item) {
        return _OrderLine(
          id: item.baleId,
          matCode: item.matCode,
          baleCode: item.baleCode,
          description: item.description,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          subtotal: item.subtotal,
        );
      }).toList();
    }

    return _selectedBales.map((bale) {
      return _OrderLine(
        id: bale.id,
        matCode: bale.matCode,
        baleCode: bale.baleCode,
        description: bale.description,
        quantity: 1,
        unitPrice: bale.sellingPrice,
        subtotal: bale.sellingPrice,
      );
    }).toList();
  }

  Widget _buildOrderItems(bool locked) {
    final lines = _orderLines;

    final saved = _savedTransaction;

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _sectionTitle('Order Items'),

              const Spacer(),

              FilledButton.icon(
                onPressed: locked ? null : _searchItem,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Search Item'),
              ),
            ],
          ),

          const SizedBox(height: 4),

          if (lines.isEmpty)
            Container(
              height: 48,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  saved == null
                      ? 'No items selected.'
                      : 'Saved item details are unavailable.',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: DataTable(
                    headingRowHeight: 32,
                    dataRowMinHeight: 32,
                    dataRowMaxHeight: 38,
                    columnSpacing: 16,
                    horizontalMargin: 10,
                    columns: [
                      const DataColumn(label: Text('#')),
                      const DataColumn(label: Text('Mat Code')),
                      const DataColumn(label: Text('Bale Code')),
                      const DataColumn(label: Text('Description')),
                      const DataColumn(label: Text('Qty'), numeric: true),
                      const DataColumn(
                        label: Text('Unit Price'),
                        numeric: true,
                      ),
                      const DataColumn(label: Text('Subtotal'), numeric: true),
                      if (saved == null)
                        const DataColumn(label: Text('Action')),
                    ],
                    rows: List.generate(lines.length, (index) {
                      final line = lines[index];

                      return DataRow(
                        cells: [
                          DataCell(Text('${index + 1}')),

                          DataCell(Text(line.matCode)),

                          DataCell(Text(line.baleCode)),

                          DataCell(
                            SizedBox(
                              width: 180,
                              child: Text(
                                line.description,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                          DataCell(Text('${line.quantity}')),

                          DataCell(Text(_money(line.unitPrice))),

                          DataCell(Text(_money(line.subtotal))),

                          if (saved == null)
                            DataCell(
                              IconButton(
                                tooltip: 'Remove Item',
                                onPressed: locked
                                    ? null
                                    : () => _removeItem(line.id),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Color(0xFFDC2626),
                                  size: 18,
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),

          if (saved != null && _details == null && lines.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Item prices shown are from the original selection. '
                'The saved order total below is authoritative.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ),

          const Divider(height: 8),

          Row(
            children: [
              Text(
                'Total Bales: '
                '${saved?.totalBales ?? _selectedBales.length}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              const Spacer(),

              const Text(
                'Total Amount',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),

              const SizedBox(width: 10),

              Text(
                _money(saved?.totalAmount ?? _totalAmount),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2563EB),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================================================
  // PAYMENT INFORMATION
  // ==================================================

  Widget _buildPaymentInformation() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Payment Information'),

          const SizedBox(height: 4),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 170,
                child: _displayField(
                  'Payment Status',
                  _savedTransaction?.paymentStatus ?? 'UNPAID',
                ),
              ),

              SizedBox(
                width: 170,
                child: _displayField(
                  'Transaction Status',
                  _savedTransaction?.transactionStatus ?? 'UNSAVED',
                ),
              ),

              SizedBox(
                width: 220,
                child: _displayField(
                  'Sales Invoice No.',
                  _savedTransaction?.invoiceNumber ?? '—',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================================================
  // ACTION BUTTONS
  // ==================================================

  Widget _buildActions({
    required bool busy,
    required bool locked,
    required bool pending,
  }) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: busy || pending || !widget.canCreateTransaction
              ? null
              : _newTransaction,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('New Transaction'),
        ),

        FilledButton.icon(
          onPressed: busy || pending || !_canRecordPayment
              ? null
              : _recordPayment,
          icon: const Icon(Icons.payments_outlined, size: 18),
          label: const Text('Record Payment'),
        ),

        FilledButton.icon(
          onPressed: locked ? null : _saveSalesOrder,
          icon: const Icon(Icons.save, size: 18),
          label: Text(busy ? 'Processing...' : 'Save Sales Order'),
        ),

        if (ref.read(authProvider).asData?.value?.isOwner == true)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            onPressed: busy || pending || !_canCancelSalesOrder
                ? null
                : _cancelSalesOrder,
            icon: const Icon(Icons.cancel_outlined, size: 18),
            label: const Text('Cancel Sales Order'),
          ),

        FilledButton.icon(
          onPressed: busy || pending || !_canConfirmRelease
              ? null
              : _confirmRelease,
          icon: const Icon(Icons.check_circle_outline, size: 18),
          label: const Text('Confirm Release'),
        ),

        SalesInvoiceAction(
          transactionId: _savedTransaction?.transactionId,
          invoiceNumber: _savedTransaction?.invoiceNumber,
          paymentStatus: _savedTransaction?.paymentStatus,
          transactionStatus: _savedTransaction?.transactionStatus,
          enabled: !busy && !pending && _knownOrder,
        ),
      ],
    );
  }
}

// ==================================================
// ORDER LINE MODEL
// ==================================================

class _OrderLine {
  final String id;
  final String matCode;
  final String baleCode;
  final String description;

  final int quantity;

  final double unitPrice;
  final double subtotal;

  const _OrderLine({
    required this.id,
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });
}
