import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'customer_registration_screen.dart';
import '../orders/customer_orders_screen.dart';
import '../orders/customer_order_form_screen.dart';

class CustomerPortalLoginScreen extends StatefulWidget {
  final String customerId;

  const CustomerPortalLoginScreen({super.key, required this.customerId});

  @override
  State<CustomerPortalLoginScreen> createState() =>
      _CustomerPortalLoginScreenState();
}

class _CustomerPortalLoginScreenState extends State<CustomerPortalLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _obscurePassword = true;

  String? _errorMessage;

  Map<String, dynamic>? _customerData;
  User? _authorizedUser;

  @override
  void initState() {
    super.initState();
    _checkExistingSession();
  }

  Future<void> _checkExistingSession() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await _verifyCustomer(user);
  }

  Future<void> _verifyCustomer(User user) async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('customers')
          .doc(widget.customerId)
          .get();

      if (!snapshot.exists) {
        throw Exception('Customer record not found.');
      }

      final data = snapshot.data()!;
      final linkedUid = data['authUid']?.toString();

      if (linkedUid != user.uid) {
        throw Exception(
          'This account is not linked to this customer profile. '
          'Please use the correct customer login.',
        );
      }

      if (data['active'] != true) {
        throw Exception('Your customer account is inactive. Contact admin.');
      }

      if (!mounted) return;

      setState(() {
        _customerData = data;
        _authorizedUser = user;
        _loading = false;
      });
    } catch (e) {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      setState(() {
        _customerData = null;
        _authorizedUser = null;
        _loading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = credential.user;
      if (user == null) {
        throw Exception('Unable to sign in. Please try again.');
      }

      await _verifyCustomer(user);
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed. Please try again.';

      if (e.code == 'invalid-credential' ||
          e.code == 'user-not-found' ||
          e.code == 'wrong-password') {
        message = 'Invalid email or password.';
      } else if (e.code == 'too-many-requests') {
        message = 'Too many attempts. Please try again later.';
      } else if (e.code == 'user-disabled') {
        message = 'This login account has been disabled.';
      }

      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    setState(() {
      _authorizedUser = null;
      _customerData = null;
      _passwordController.clear();
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_authorizedUser != null && _customerData != null) {
      return _CustomerDashboard(
        customerId: widget.customerId,
        customerData: _customerData!,
        onLogout: _logout,
      );
    }

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.business_rounded,
                        size: 54,
                        color: Color(0xFF2563EB),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Customer Portal',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in to access your account',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 28),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              !RegExp(
                                r'^[^@]+@[^@]+\.[^@]+$',
                              ).hasMatch(value.trim())) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Enter your password';
                          }
                          return null;
                        },
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: _loading ? null : _login,
                          child: const Text('Login to Customer Portal'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomerRegistrationScreen(
                                customerId: widget.customerId,
                              ),
                            ),
                          );
                        },
                        child: const Text('New customer? Register here'),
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

// ======================================================
// CUSTOMER DASHBOARD
// ======================================================

class _CustomerDashboard extends StatelessWidget {
  final String customerId;
  final Map<String, dynamic> customerData;
  final Future<void> Function() onLogout;

  const _CustomerDashboard({
    required this.customerId,
    required this.customerData,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final name = customerData['name']?.toString() ?? 'Customer';
    final shopName = customerData['shopName']?.toString() ?? '';
    final email = customerData['email']?.toString() ?? '';
    final contact = customerData['contactNumber']?.toString() ?? '';
    final address = customerData['address']?.toString() ?? '';
    final creditLimit = (customerData['creditLimit'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, $name',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (shopName.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(shopName),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My Profile',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 24),
                  _ProfileRow(label: 'Name', value: name),
                  _ProfileRow(label: 'Shop', value: shopName),
                  _ProfileRow(label: 'Email', value: email),
                  _ProfileRow(label: 'Contact', value: contact),
                  _ProfileRow(label: 'Address', value: address),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Assigned Credit Limit',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _money(creditLimit),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.shopping_bag_outlined,
                color: Color(0xFF2563EB),
              ),
              title: const Text(
                'My Orders',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'View your submitted orders and their status',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CustomerOrdersScreen(customerId: customerId),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.add_shopping_cart_outlined,
                color: Color(0xFF2563EB),
              ),
              title: const Text(
                'New Order Request',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Submit a new order request to the Sales Team',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CustomerOrderFormScreen(customerId: customerId),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _CustomerDueAndPayments(customerId: customerId),
          const SizedBox(height: 16),
          const _DashboardComingSoon(
            title: 'Invoices & Documents',
            icon: Icons.receipt_long_outlined,
          ),
        ],
      ),
    );
  }
}

// ======================================================
// CUSTOMER DUE AND PAYMENT HISTORY (READ ONLY)
// ======================================================

class _CustomerDueAndPayments extends StatelessWidget {
  final String customerId;

  const _CustomerDueAndPayments({required this.customerId});

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';

  @override
  Widget build(BuildContext context) {
    final accountRef = FirebaseFirestore.instance
        .collection('customer_accounts')
        .doc(customerId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: accountRef.snapshots(),
      builder: (context, accountSnapshot) {
        if (accountSnapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                'Unable to load your due details: ${accountSnapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        if (accountSnapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (!accountSnapshot.hasData || !accountSnapshot.data!.exists) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Outstanding Dues & Payment History',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  Text('Your opening due has not been added yet.'),
                ],
              ),
            ),
          );
        }

        final account = accountSnapshot.data!.data()!;
        final openingDue = (account['openingDue'] as num?) ?? 0;
        final totalPaid = (account['totalPaid'] as num?) ?? 0;
        final remainingDue = (account['remainingDue'] as num?) ?? 0;
        final openingDate = (account['openingDueDate'] as Timestamp?)?.toDate();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Outstanding Dues & Payment History',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _CustomerBalanceTile(
                      label: 'Opening Due',
                      amount: openingDue,
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                    _CustomerBalanceTile(
                      label: 'Total Paid',
                      amount: totalPaid,
                      icon: Icons.payments_outlined,
                    ),
                    _CustomerBalanceTile(
                      label: 'Remaining Due',
                      amount: remainingDue,
                      icon: Icons.pending_actions_outlined,
                      emphasize: true,
                    ),
                  ],
                ),
                if (openingDate != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Opening due date: ${_date(openingDate)}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
                const Divider(height: 28),
                const Text(
                  'Payment History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: accountRef
                      .collection('payments')
                      .orderBy('paymentDate', descending: true)
                      .snapshots(),
                  builder: (context, paymentSnapshot) {
                    if (paymentSnapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Unable to load payment history: ${paymentSnapshot.error}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      );
                    }

                    if (paymentSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(18),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final payments = paymentSnapshot.data?.docs ?? [];
                    final visiblePayments = payments.where((doc) {
                      return doc.data()['isVoided'] != true;
                    }).toList();

                    if (visiblePayments.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('No payments recorded yet.'),
                      );
                    }

                    return Column(
                      children: visiblePayments.map((payment) {
                        final data = payment.data();
                        final amount = (data['amount'] as num?) ?? 0;
                        final method =
                            data['paymentMethod']?.toString() ?? 'Other';
                        final paymentDate = (data['paymentDate'] as Timestamp?)
                            ?.toDate();
                        final reference =
                            data['referenceNumber']?.toString() ?? '';
                        final remarks = data['remarks']?.toString() ?? '';

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            child: Icon(Icons.check_circle_outline),
                          ),
                          title: Text(
                            _money(amount),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '$method • ${paymentDate == null ? 'Date unavailable' : _date(paymentDate)}'
                            '${reference.isEmpty ? '' : '\nReference: $reference'}'
                            '${remarks.isEmpty ? '' : '\n$remarks'}',
                          ),
                          isThreeLine:
                              reference.isNotEmpty || remarks.isNotEmpty,
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CustomerBalanceTile extends StatelessWidget {
  final String label;
  final num amount;
  final IconData icon;
  final bool emphasize;

  const _CustomerBalanceTile({
    required this.label,
    required this.amount,
    required this.icon,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 145),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: emphasize
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            _money(amount),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

String _money(num amount) => '₹${amount.toStringAsFixed(2)}';

// ======================================================
// PROFILE ROW
// ======================================================

class _ProfileRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// COMING SOON
// ======================================================

class _DashboardComingSoon extends StatelessWidget {
  final String title;
  final IconData icon;

  const _DashboardComingSoon({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: const Text('Coming soon'),
      ),
    );
  }
}
