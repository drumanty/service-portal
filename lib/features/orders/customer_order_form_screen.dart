import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomerOrderFormScreen extends StatefulWidget {
  final String customerId;

  const CustomerOrderFormScreen({super.key, required this.customerId});

  @override
  State<CustomerOrderFormScreen> createState() =>
      _CustomerOrderFormScreenState();
}

class _CustomerOrderFormScreenState extends State<CustomerOrderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _estimateController = TextEditingController();
  final _transportNameController = TextEditingController();
  final _transportAddressController = TextEditingController();
  final _transportContactController = TextEditingController();
  final _remarksController = TextEditingController();
  final _partialCreditController = TextEditingController();

  String _creditUsage = 'none';
  bool _advancePayment = false;
  bool _submitting = false;

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in again.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final customerRef = FirebaseFirestore.instance
          .collection('customers')
          .doc(widget.customerId);

      final customerSnapshot = await customerRef.get();

      if (!customerSnapshot.exists) {
        throw Exception('Customer record not found.');
      }

      final customer = customerSnapshot.data()!;

      if (customer['authUid'] != user.uid || customer['active'] != true) {
        throw Exception('You are not authorized to submit this order.');
      }

      final requestedCredit = _creditUsage == 'partial'
          ? double.parse(_partialCreditController.text.trim())
          : null;

      await FirebaseFirestore.instance.collection('orders').add({
        'customerId': widget.customerId,
        'customerUid': user.uid,
        'customerName': customer['name'] ?? '',
        'shopName': customer['shopName'] ?? '',

        'estimateNumber': _estimateController.text.trim(),
        'transportName': _transportNameController.text.trim(),
        'transportAddress': _transportAddressController.text.trim(),
        'transportContact': _transportContactController.text.trim(),
        'remarks': _remarksController.text.trim(),

        'advancePayment': _advancePayment,
        'creditUsage': _creditUsage,
        'requestedCreditAmount': requestedCredit,

        'status': 'pending_sales_review',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to submit order: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline,
          color: Colors.green,
          size: 55,
        ),
        title: const Text('Order Request Submitted'),
        content: const Text(
          'Your order request is under the Sales Team. '
          'The team will review your request and update you.',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    _formKey.currentState?.reset();
    _estimateController.clear();
    _transportNameController.clear();
    _transportAddressController.clear();
    _transportContactController.clear();
    _remarksController.clear();
    _partialCreditController.clear();

    setState(() {
      _creditUsage = 'none';
      _advancePayment = false;
    });
  }

  @override
  void dispose() {
    _estimateController.dispose();
    _transportNameController.dispose();
    _transportAddressController.dispose();
    _transportContactController.dispose();
    _remarksController.dispose();
    _partialCreditController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit Order Request')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 750),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Order Information'),
                        TextFormField(
                          controller: _estimateController,
                          decoration: _decoration(
                            'Estimate Number',
                            Icons.numbers,
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter estimate number'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _transportNameController,
                          decoration: _decoration(
                            'Transport Name',
                            Icons.local_shipping_outlined,
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter transport name'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _transportAddressController,
                          maxLines: 3,
                          decoration: _decoration(
                            'Transport Address',
                            Icons.location_on_outlined,
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter transport address'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _transportContactController,
                          keyboardType: TextInputType.phone,
                          decoration: _decoration(
                            'Transport Contact Number (Optional)',
                            Icons.phone_outlined,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _remarksController,
                          maxLines: 3,
                          decoration: _decoration(
                            'Remarks (Optional)',
                            Icons.notes_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Payment Preferences'),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Advance Payment'),
                          subtitle: const Text(
                            'If you want to make an advance payment for this order to get 5% discount.',
                          ),
                          value: _advancePayment,
                          onChanged: (value) {
                            setState(() => _advancePayment = value);
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          'Credit Usage',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        RadioGroup<String>(
                          groupValue: _creditUsage,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _creditUsage = value);
                            }
                          },
                          child: const Column(
                            children: [
                              RadioListTile<String>(
                                value: 'full',
                                title: Text('Full Credit'),
                                subtitle: Text(
                                  'Request to use the available credit limit.',
                                ),
                                contentPadding: EdgeInsets.zero,
                              ),
                              RadioListTile<String>(
                                value: 'partial',
                                title: Text('Partial Credit'),
                                subtitle: Text(
                                  'Specify the credit amount you want to use.',
                                ),
                                contentPadding: EdgeInsets.zero,
                              ),
                              RadioListTile<String>(
                                value: 'none',
                                title: Text('No Credit'),
                                subtitle: Text('I do not want to use credit.'),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ],
                          ),
                        ),
                        if (_creditUsage == 'partial') ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _partialCreditController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _decoration(
                              'Credit Amount (₹)',
                              Icons.currency_rupee,
                            ),
                            validator: (value) {
                              if (_creditUsage != 'partial') return null;

                              final amount = double.tryParse(
                                value?.trim() ?? '',
                              );

                              if (amount == null || amount <= 0) {
                                return 'Enter a valid credit amount';
                              }

                              return null;
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _submitOrder,
                    icon: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined),
                    label: Text(
                      _submitting ? 'Submitting...' : 'Submit Order Request',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
