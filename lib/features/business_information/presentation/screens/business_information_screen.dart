import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/dialogs/change_password_dialog.dart';
import '../../domain/entities/business_information.dart';
import '../providers/business_information_provider.dart';

class BusinessInformationScreen extends ConsumerWidget {
  const BusinessInformationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.asData?.value;

    if (auth.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user == null || !user.isActive) {
      return const Center(
        child: Text('Authentication required.'),
      );
    }

    final information = user.isOwner
        ? ref.watch(businessInformationProvider)
        : null;

    return Padding(
      padding: const EdgeInsets.all(4),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (information != null) ...[
                  information.when(
                    data: (data) =>
                        _BusinessInformationForm(information: data),
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (error, stackTrace) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Unable to load business information.',
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            minimumSize: const Size(0, 36),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () => ref.invalidate(
                            businessInformationProvider,
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                _buildAccountSecurityCard(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountSecurityCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          const Text(
            'Account Security',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              textStyle: const TextStyle(fontSize: 12),
            ),
            onPressed: () => ChangePasswordDialog.show(context),
            icon: const Icon(
              Icons.lock_outline,
              size: 16,
            ),
            label: const Text('Change Password'),
          ),
        ],
      ),
    );
  }
}
class _BusinessInformationForm extends ConsumerStatefulWidget {
  final BusinessInformation information;

  const _BusinessInformationForm({required this.information});

  @override
  ConsumerState<_BusinessInformationForm> createState() =>
      _BusinessInformationFormState();
}

class _BusinessInformationFormState
    extends ConsumerState<_BusinessInformationForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _contact = TextEditingController();

  late BusinessInformation _saved;
  String? _message;
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _loadInformation(widget.information);
  }

  @override
  void didUpdateWidget(covariant _BusinessInformationForm oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.information.updatedAt != widget.information.updatedAt) {
      _saved = widget.information;
    }
  }

  void _loadInformation(BusinessInformation information) {
    _saved = information;
    _name.text = information.businessName;
    _address.text = information.businessAddress ?? '';
    _contact.text = information.contactNumber ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _message = null;
    });

    try {
      final result = await ref
          .read(businessInformationControllerProvider.notifier)
          .saveBusinessInformation(
            businessName: _name.text,
            businessAddress: _address.text,
            contactNumber: _contact.text,
          );

      if (!mounted) return;

      setState(() {
        _loadInformation(result);
        _success = true;
        _message = 'Business information saved successfully.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _success = false;
        _message = 'Unable to save business information. Please try again.';
      });
    }
  }

  void _reset() {
    _formKey.currentState?.reset();

    setState(() {
      _loadInformation(_saved);
      _message = null;
    });
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required int limit,
    required bool enabled,
    bool requiredField = false,
    int lines = 1,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      maxLines: lines,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12),
        isDense: true,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      validator: (value) {
        final text = (value ?? '').trim();

        if (requiredField && text.isEmpty) {
          return 'This field is required.';
        }

        if (text.length > limit) {
          return 'Maximum of $limit characters.';
        }

        return null;
      },
    );
  }

  Widget _buildNameAndContact({required bool saving}) {
    final nameField = _field(
      controller: _name,
      label: 'Business Name *',
      limit: 120,
      enabled: !saving,
      requiredField: true,
    );

    final contactField = _field(
      controller: _contact,
      label: 'Contact Number (Optional)',
      limit: 40,
      enabled: !saving,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [nameField, const SizedBox(height: 8), contactField],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: nameField),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: contactField),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(businessInformationControllerProvider).isLoading;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.business, size: 18, color: Color(0xFF2563EB)),
                SizedBox(width: 6),
                Text(
                  'Business Information',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (!_saved.isConfigured) ...[
              const Text(
                'Complete the business information before generating invoices.',
                style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
              ),
              const SizedBox(height: 8),
            ],
            _buildNameAndContact(saving: saving),
            const SizedBox(height: 8),
            _field(
              controller: _address,
              label: 'Business Address *',
              limit: 400,
              enabled: !saving,
              requiredField: true,
              lines: 2,
            ),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(
                _message!,
                style: TextStyle(
                  fontSize: 12,
                  color: _success
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFDC2626),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  onPressed: saving ? null : _reset,
                  child: const Text('Reset'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  onPressed: saving ? null : _save,
                  icon: const Icon(Icons.save, size: 16),
                  label: Text(saving ? 'Saving...' : 'Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
