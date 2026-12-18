import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminCustomerPaymentsScreen extends StatefulWidget {
  const AdminCustomerPaymentsScreen({super.key});

  @override
  State<AdminCustomerPaymentsScreen> createState() =>
      _AdminCustomerPaymentsScreenState();
}

class _AdminCustomerPaymentsScreenState
    extends State<AdminCustomerPaymentsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String? _selectedCustomerId;

  String _money(num? value) => '₹${(value ?? 0).toStringAsFixed(2)}';

  Future<void> _showOpeningDueDialog(
    String customerId,
    Map<String, dynamic> customer,
    Map<String, dynamic>? account,
  ) async {
    final amountController = TextEditingController(
      text: account == null
          ? ''
          : ((account['openingDue'] as num?) ?? 0).toStringAsFixed(2),
    );
    DateTime selectedDate =
        (account?['openingDueDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(account == null ? 'Set Opening Due' : 'Edit Opening Due'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Opening due amount',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final amount = double.tryParse(value?.trim() ?? '');
                      if (amount == null || amount < 0) {
                        return 'Enter a valid amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Opening due date'),
                    subtitle: Text(_date(selectedDate)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        final amount = double.parse(
                          amountController.text.trim(),
                        );
                        final paid =
                            (account?['totalPaid'] as num?)?.toDouble() ?? 0;
                        final uid = FirebaseAuth.instance.currentUser?.uid;
                        final ref = _db
                            .collection('customer_accounts')
                            .doc(customerId);
                        final data = <String, dynamic>{
                          'customerId': customerId,
                          'customerUid': customer['authUid'],
                          'customerName': customer['name'] ?? '',
                          'shopName': customer['shopName'] ?? '',
                          'openingDue': amount,
                          'openingDueDate': Timestamp.fromDate(selectedDate),
                          'totalPaid': paid,
                          'remainingDue': (amount - paid) > 0
                              ? amount - paid
                              : 0,
                          'advanceBalance': (paid - amount) > 0
                              ? paid - amount
                              : 0,
                          'updatedAt': FieldValue.serverTimestamp(),
                          'updatedBy': uid,
                        };
                        if (account == null) {
                          data['createdAt'] = FieldValue.serverTimestamp();
                          data['createdBy'] = uid;
                        }
                        await ref.set(data, SetOptions(merge: true));
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        _message('Opening due saved.');
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _message('Unable to save opening due: $e');
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    amountController.dispose();
  }

  Future<void> _showPaymentDialog({
    required String customerId,
    required Map<String, dynamic> customer,
    required Map<String, dynamic> account,
    DocumentSnapshot<Map<String, dynamic>>? payment,
  }) async {
    final data = payment?.data();
    final amountController = TextEditingController(
      text: data == null ? '' : ((data['amount'] as num?) ?? 0).toString(),
    );
    final referenceController = TextEditingController(
      text: data?['referenceNumber']?.toString() ?? '',
    );
    final remarksController = TextEditingController(
      text: data?['remarks']?.toString() ?? '',
    );
    String method = data?['paymentMethod']?.toString() ?? 'Cash';
    DateTime paymentDate =
        (data?['paymentDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(data == null ? 'Record Payment' : 'Edit Payment'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Payment amount',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final amount = double.tryParse(value?.trim() ?? '');
                        if (amount == null || amount <= 0) {
                          return 'Enter an amount greater than zero';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: method,
                      decoration: const InputDecoration(
                        labelText: 'Payment method',
                        border: OutlineInputBorder(),
                      ),
                      items:
                          const [
                                'Cash',
                                'Bank Transfer',
                                'UPI',
                                'Cheque',
                                'Other',
                              ]
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => method = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Payment date'),
                      subtitle: Text(_date(paymentDate)),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: paymentDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => paymentDate = picked);
                        }
                      },
                    ),
                    TextFormField(
                      controller: referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Transaction / reference number (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: remarksController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Remarks (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _savePayment(
                          customerId: customerId,
                          customer: customer,
                          account: account,
                          payment: payment,
                          amount: double.parse(amountController.text.trim()),
                          method: method,
                          date: paymentDate,
                          reference: referenceController.text.trim(),
                          remarks: remarksController.text.trim(),
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        _message(
                          data == null
                              ? 'Payment recorded.'
                              : 'Payment updated.',
                        );
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _message('Unable to save payment: $e');
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );
    amountController.dispose();
    referenceController.dispose();
    remarksController.dispose();
  }

  Future<void> _savePayment({
    required String customerId,
    required Map<String, dynamic> customer,
    required Map<String, dynamic> account,
    required DocumentSnapshot<Map<String, dynamic>>? payment,
    required double amount,
    required String method,
    required DateTime date,
    required String reference,
    required String remarks,
  }) async {
    final accountRef = _db.collection('customer_accounts').doc(customerId);
    final paymentRef =
        payment?.reference ?? accountRef.collection('payments').doc();
    final uid = FirebaseAuth.instance.currentUser?.uid;

    await _db.runTransaction((transaction) async {
      final accountSnapshot = await transaction.get(accountRef);
      if (!accountSnapshot.exists) {
        throw Exception('Set the opening due before recording payments.');
      }
      final accountData = accountSnapshot.data()!;
      final oldPaymentSnapshot = await transaction.get(paymentRef);
      final oldData = oldPaymentSnapshot.data();
      if (oldData?['isVoided'] == true) {
        throw Exception('This payment has been voided.');
      }

      final currentPaid = (accountData['totalPaid'] as num?)?.toDouble() ?? 0;
      final oldAmount = oldData == null
          ? 0.0
          : ((oldData['amount'] as num?)?.toDouble() ?? 0);
      final newPaid = currentPaid - oldAmount + amount;
      final openingDue = (accountData['openingDue'] as num?)?.toDouble() ?? 0;

      if (newPaid < 0) {
        throw Exception(
          'The payment total is invalid. Please check the payment history.',
        );
      }

      final paymentData = <String, dynamic>{
        'customerId': customerId,
        'customerUid': customer['authUid'],
        'amount': amount,
        'paymentDate': Timestamp.fromDate(date),
        'paymentMethod': method,
        'referenceNumber': reference,
        'remarks': remarks,
        'isVoided': false,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      };
      if (oldData == null) {
        paymentData['createdAt'] = FieldValue.serverTimestamp();
        paymentData['createdBy'] = uid;
      }
      transaction.set(paymentRef, paymentData, SetOptions(merge: true));
      final netBalance = openingDue - newPaid;
      transaction.update(accountRef, {
        'totalPaid': newPaid,
        'remainingDue': netBalance > 0 ? netBalance : 0,
        'advanceBalance': netBalance < 0 ? -netBalance : 0,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    });
  }

  Future<void> _voidPayment(
    String customerId,
    DocumentSnapshot<Map<String, dynamic>> payment,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Void payment?'),
        content: const Text(
          'This payment will remain in the history but will no longer reduce the outstanding due.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Void payment'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final accountRef = _db.collection('customer_accounts').doc(customerId);
    final paymentRef = payment.reference;
    final uid = FirebaseAuth.instance.currentUser?.uid;

    try {
      await _db.runTransaction((transaction) async {
        final accountSnapshot = await transaction.get(accountRef);
        final paymentSnapshot = await transaction.get(paymentRef);
        if (!accountSnapshot.exists || !paymentSnapshot.exists) {
          throw Exception('Account or payment record not found.');
        }
        final paymentData = paymentSnapshot.data()!;
        if (paymentData['isVoided'] == true) return;
        final accountData = accountSnapshot.data()!;
        final oldAmount = (paymentData['amount'] as num?)?.toDouble() ?? 0;
        final paid = (accountData['totalPaid'] as num?)?.toDouble() ?? 0;
        final opening = (accountData['openingDue'] as num?)?.toDouble() ?? 0;
        final newPaid = paid - oldAmount;
        transaction.update(paymentRef, {
          'isVoided': true,
          'voidedAt': FieldValue.serverTimestamp(),
          'voidedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': uid,
        });
        final netBalance = opening - newPaid;
        transaction.update(accountRef, {
          'totalPaid': newPaid,
          'remainingDue': netBalance > 0 ? netBalance : 0,
          'advanceBalance': netBalance < 0 ? -netBalance : 0,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': uid,
        });
      });
      _message('Payment voided.');
    } catch (e) {
      _message('Unable to void payment: $e');
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _db.collection('customers').orderBy('name').snapshots(),
      builder: (context, customerSnapshot) {
        if (customerSnapshot.hasError) {
          return Center(
            child: Text('Unable to load customers: ${customerSnapshot.error}'),
          );
        }
        if (!customerSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final customers = customerSnapshot.data!.docs;
        if (customers.isEmpty) {
          return const Center(child: Text('No customers found.'));
        }

        final selected = customers.any((doc) => doc.id == _selectedCustomerId)
            ? _selectedCustomerId!
            : customers.first.id;
        if (_selectedCustomerId != selected) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedCustomerId = selected);
          });
        }
        final customerDoc = customers.firstWhere((doc) => doc.id == selected);
        final customer = customerDoc.data();

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Customer Due & Payment History',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Set the opening due and record payments received from customers.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: DropdownButtonFormField<String>(
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Select customer',
                    border: OutlineInputBorder(),
                  ),
                  items: customers.map((doc) {
                    final data = doc.data();
                    final name = data['name']?.toString() ?? 'Customer';
                    final shop = data['shopName']?.toString() ?? '';
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(
                        shop.isEmpty ? name : '$name — $shop',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCustomerId = value);
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _CustomerAccountPanel(
                  key: ValueKey(selected),
                  customerId: selected,
                  customer: customer,
                  money: _money,
                  date: _date,
                  onSetOpeningDue: (account) =>
                      _showOpeningDueDialog(selected, customer, account),
                  onAddPayment: (account) => _showPaymentDialog(
                    customerId: selected,
                    customer: customer,
                    account: account,
                  ),
                  onEditPayment: (account, payment) => _showPaymentDialog(
                    customerId: selected,
                    customer: customer,
                    account: account,
                    payment: payment,
                  ),
                  onVoidPayment: (payment) => _voidPayment(selected, payment),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CustomerAccountPanel extends StatelessWidget {
  final String customerId;
  final Map<String, dynamic> customer;
  final String Function(num?) money;
  final String Function(DateTime) date;
  final ValueChanged<Map<String, dynamic>?> onSetOpeningDue;
  final ValueChanged<Map<String, dynamic>> onAddPayment;
  final void Function(
    Map<String, dynamic>,
    DocumentSnapshot<Map<String, dynamic>>,
  )
  onEditPayment;
  final ValueChanged<DocumentSnapshot<Map<String, dynamic>>> onVoidPayment;

  const _CustomerAccountPanel({
    super.key,
    required this.customerId,
    required this.customer,
    required this.money,
    required this.date,
    required this.onSetOpeningDue,
    required this.onAddPayment,
    required this.onEditPayment,
    required this.onVoidPayment,
  });

  @override
  Widget build(BuildContext context) {
    final accountRef = FirebaseFirestore.instance
        .collection('customer_accounts')
        .doc(customerId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: accountRef.snapshots(),
      builder: (context, accountSnapshot) {
        if (accountSnapshot.hasError) {
          return Center(
            child: Text('Unable to load account: ${accountSnapshot.error}'),
          );
        }
        if (!accountSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final exists = accountSnapshot.data!.exists;
        final account = accountSnapshot.data!.data();
        if (!exists || account == null) {
          return Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 44),
                    const SizedBox(height: 12),
                    Text(
                      customer['name']?.toString() ?? 'Customer',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text('No opening due has been recorded yet.'),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => onSetOpeningDue(null),
                      icon: const Icon(Icons.add),
                      label: const Text('Set Opening Due'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final opening = (account['openingDue'] as num?) ?? 0;
        final paid = (account['totalPaid'] as num?) ?? 0;
        final remaining = (account['remainingDue'] as num?) ?? 0;
        final advance = (account['advanceBalance'] as num?) ?? 0;
        final openingDate = (account['openingDueDate'] as Timestamp?)?.toDate();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _BalanceCard(
                  title: 'Opening Due',
                  value: money(opening),
                  icon: Icons.account_balance_wallet_outlined,
                ),
                _BalanceCard(
                  title: 'Total Received',
                  value: money(paid),
                  icon: Icons.payments_outlined,
                ),
                _BalanceCard(
                  title: 'Remaining Due',
                  value: money(remaining),
                  icon: Icons.pending_actions_outlined,
                ),
                _BalanceCard(
                  title: 'Advance Balance',
                  value: money(advance),
                  icon: Icons.account_balance_wallet,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Payments above the opening due are saved as an advance balance.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Opening date: ${openingDate == null ? '—' : date(openingDate)}',
                ),
                OutlinedButton.icon(
                  onPressed: () => onSetOpeningDue(account),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Opening Due'),
                ),
                FilledButton.icon(
                  onPressed: () => onAddPayment(account),
                  icon: const Icon(Icons.add),
                  label: const Text('Record Payment'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Payment History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: accountRef
                    .collection('payments')
                    .orderBy('paymentDate', descending: true)
                    .snapshots(),
                builder: (context, paymentSnapshot) {
                  if (paymentSnapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load payments: ${paymentSnapshot.error}',
                      ),
                    );
                  }
                  if (!paymentSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final payments = paymentSnapshot.data!.docs;
                  if (payments.isEmpty) {
                    return const Center(
                      child: Text('No payments recorded yet.'),
                    );
                  }
                  return ListView.separated(
                    itemCount: payments.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final payment = payments[index];
                      final data = payment.data();
                      final voided = data['isVoided'] == true;
                      final amount = (data['amount'] as num?) ?? 0;
                      final paymentDate = (data['paymentDate'] as Timestamp?)
                          ?.toDate();
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(
                              voided ? Icons.block : Icons.payments_outlined,
                            ),
                          ),
                          title: Text(
                            money(amount),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              decoration: voided
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            '${data['paymentMethod'] ?? 'Other'} • ${paymentDate == null ? '—' : date(paymentDate)}'
                            '${(data['referenceNumber'] ?? '').toString().isEmpty ? '' : '\nRef: ${data['referenceNumber']}'}'
                            '${(data['remarks'] ?? '').toString().isEmpty ? '' : '\n${data['remarks']}'}'
                            '${voided ? '\nVOIDED' : ''}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            enabled: !voided,
                            onSelected: (value) {
                              if (value == 'edit') {
                                onEditPayment(account, payment);
                              } else if (value == 'void') {
                                onVoidPayment(payment);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(value: 'void', child: Text('Void')),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _BalanceCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 5),
                    Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
