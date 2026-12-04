import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/customer_model.dart';
import '../../services/customer_service.dart';

class AddCustomerScreen extends StatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _shop = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _credit = TextEditingController();

  final _service = CustomerService();

  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _shop.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _credit.dispose();
    super.dispose();
  }

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final customer = CustomerModel(
        id: '',
        name: _name.text.trim(),
        shopName: _shop.text.trim(),
        address: _address.text.trim(),
        contactNumber: _phone.text.trim(),
        email: _email.text.trim().toLowerCase(),
        creditLimit: double.parse(_credit.text.trim()),
      );

      // Firestore generates a unique customer ID.
      final customerId = await _service.createCustomer(customer);

      if (!mounted) return;

      // Default Flutter Web hash URL format.
      final portalUrl = '${Uri.base.origin}/#/${'customer'}/$customerId';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 10),
                Expanded(child: Text('Customer Created')),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Customer profile has been saved successfully.'),
                  const SizedBox(height: 18),
                  const Text(
                    'Customer ID',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  SelectableText(customerId),
                  const SizedBox(height: 18),
                  const Text(
                    'Unique Customer Portal URL',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      portalUrl,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: portalUrl));

                        if (!dialogContext.mounted) return;

                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(content: Text('Customer URL copied')),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy Customer URL'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The customer will need to register and create a '
                    'password before accessing their account.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Done'),
              ),
            ],
          );
        },
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save customer: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType? keyboardType,
    bool required = true,
    String? Function(String?)? customValidator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (required && (value == null || value.trim().isEmpty)) {
          return '$label is required';
        }

        if (customValidator != null) {
          return customValidator(value);
        }

        if (label == 'Credit Limit') {
          final amount = double.tryParse(value?.trim() ?? '');
          if (amount == null || !amount.isFinite || amount < 0) {
            return 'Enter a valid credit limit';
          }
        }

        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Customer')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Customer Information',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _field('Customer Name', _name),
                      const SizedBox(height: 16),
                      _field('Shop Name', _shop),
                      const SizedBox(height: 16),
                      _field('Address', _address, maxLines: 3),
                      const SizedBox(height: 16),
                      _field(
                        'Contact Number',
                        _phone,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 16),
                      _field(
                        'Email Address',
                        _email,
                        keyboardType: TextInputType.emailAddress,
                        customValidator: (value) {
                          final email = value?.trim() ?? '';
                          if (!RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(email)) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _field(
                        'Credit Limit',
                        _credit,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _loading ? null : _saveCustomer,
                          icon: _loading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save),
                          label: Text(_loading ? 'Saving...' : 'Save Customer'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
