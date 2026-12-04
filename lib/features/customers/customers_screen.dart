import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/customer_model.dart';
import '../../services/customer_service.dart';
import 'add_customer_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final CustomerService _service = CustomerService();
  final TextEditingController _searchController = TextEditingController();

  String _search = '';
  String _filter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Generate the customer's permanent portal URL.
  String _customerPortalUrl(CustomerModel customer) {
    return '${Uri.base.origin}/#/customer/${customer.id}';
  }

  // Copy customer URL.
  Future<void> _copyCustomerUrl(CustomerModel customer) async {
    final url = _customerPortalUrl(customer);

    try {
      await Clipboard.setData(ClipboardData(text: url));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer portal URL copied successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to copy URL: $e')));
    }
  }

  List<CustomerModel> _filterCustomers(List<CustomerModel> customers) {
    return customers.where((customer) {
      final query = _search.toLowerCase();

      final matchesSearch =
          customer.name.toLowerCase().contains(query) ||
          customer.shopName.toLowerCase().contains(query) ||
          customer.contactNumber.toLowerCase().contains(query) ||
          customer.email.toLowerCase().contains(query) ||
          customer.address.toLowerCase().contains(query);

      final matchesStatus =
          _filter == 'All' ||
          (_filter == 'Active' && customer.active) ||
          (_filter == 'Inactive' && !customer.active);

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _editCustomer(CustomerModel customer) async {
    final name = TextEditingController(text: customer.name);
    final shop = TextEditingController(text: customer.shopName);
    final address = TextEditingController(text: customer.address);
    final phone = TextEditingController(text: customer.contactNumber);
    final email = TextEditingController(text: customer.email);
    final credit = TextEditingController(
      text: customer.creditLimit.toStringAsFixed(2),
    );

    final formKey = GlobalKey<FormState>();

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          bool saving = false;

          return StatefulBuilder(
            builder: (dialogBuilderContext, setDialogState) {
              Widget field(
                String label,
                TextEditingController controller, {
                TextInputType? keyboardType,
                int maxLines = 1,
              }) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: TextFormField(
                    controller: controller,
                    keyboardType: keyboardType,
                    maxLines: maxLines,
                    decoration: InputDecoration(
                      labelText: label,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return '$label is required';
                      }

                      if (label == 'Credit Limit') {
                        final amount = double.tryParse(value.trim());
                        if (amount == null || !amount.isFinite || amount < 0) {
                          return 'Enter a valid credit limit';
                        }
                      }

                      return null;
                    },
                  ),
                );
              }

              return AlertDialog(
                title: const Text('Edit Customer'),
                content: SizedBox(
                  width: 480,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          field('Customer Name', name),
                          field('Shop Name', shop),
                          field('Address', address, maxLines: 3),
                          field(
                            'Contact Number',
                            phone,
                            keyboardType: TextInputType.phone,
                          ),
                          field(
                            'Email Address',
                            email,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          field(
                            'Credit Limit',
                            credit,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            setDialogState(() => saving = true);

                            try {
                              await _service.updateCustomer(customer.id, {
                                'name': name.text.trim(),
                                'shopName': shop.text.trim(),
                                'address': address.text.trim(),
                                'contactNumber': phone.text.trim(),
                                'email': email.text.trim(),
                                'creditLimit': double.parse(credit.text.trim()),
                              });

                              if (!mounted || !dialogContext.mounted) {
                                return;
                              }

                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Customer updated successfully',
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (!mounted || !dialogContext.mounted) {
                                return;
                              }

                              setDialogState(() => saving = false);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Update failed: $e')),
                              );
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Changes'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      name.dispose();
      shop.dispose();
      address.dispose();
      phone.dispose();
      email.dispose();
      credit.dispose();
    }
  }

  Future<void> _toggleStatus(CustomerModel customer) async {
    final newStatus = !customer.active;

    try {
      await _service.updateAccountStatus(customer.id, newStatus);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus
                ? 'Customer account activated'
                : 'Customer account deactivated',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Status update failed: $e')));
    }
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CustomerModel>>(
      stream: _service.getCustomers(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Unable to load customers: ${snapshot.error}'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final allCustomers = snapshot.data ?? [];
        final customers = _filterCustomers(allCustomers);

        final activeCount = allCustomers.where((c) => c.active).length;
        final inactiveCount = allCustomers.length - activeCount;

        final totalCredit = allCustomers.fold<double>(
          0,
          (sum, customer) => sum + customer.creditLimit,
        );

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FB),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customers',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Manage customer profiles, credit limits and portal links',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddCustomerScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Customer'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 650) {
                      return Column(
                        children: [
                          _summaryCard(
                            'Total Customers',
                            '${allCustomers.length}',
                            Icons.people,
                            Colors.blue,
                          ),
                          _summaryCard(
                            'Active',
                            '$activeCount',
                            Icons.check_circle,
                            Colors.green,
                          ),
                          _summaryCard(
                            'Inactive',
                            '$inactiveCount',
                            Icons.block,
                            Colors.red,
                          ),
                          _summaryCard(
                            'Total Credit',
                            '₹${totalCredit.toStringAsFixed(0)}',
                            Icons.account_balance_wallet,
                            Colors.orange,
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(
                          child: _summaryCard(
                            'Total Customers',
                            '${allCustomers.length}',
                            Icons.people,
                            Colors.blue,
                          ),
                        ),
                        Expanded(
                          child: _summaryCard(
                            'Active',
                            '$activeCount',
                            Icons.check_circle,
                            Colors.green,
                          ),
                        ),
                        Expanded(
                          child: _summaryCard(
                            'Inactive',
                            '$inactiveCount',
                            Icons.block,
                            Colors.red,
                          ),
                        ),
                        Expanded(
                          child: _summaryCard(
                            'Total Credit',
                            '₹${totalCredit.toStringAsFixed(0)}',
                            Icons.account_balance_wallet,
                            Colors.orange,
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 22),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() => _search = value.trim());
                        },
                        decoration: const InputDecoration(
                          hintText: 'Search customer, shop or phone...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<String>(
                      value: _filter,
                      items: const [
                        DropdownMenuItem(value: 'All', child: Text('All')),
                        DropdownMenuItem(
                          value: 'Active',
                          child: Text('Active'),
                        ),
                        DropdownMenuItem(
                          value: 'Inactive',
                          child: Text('Inactive'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _filter = value);
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Expanded(
                  child: customers.isEmpty
                      ? const Center(child: Text('No customers found.'))
                      : Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            itemCount: customers.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final customer = customers[index];
                              final portalUrl = _customerPortalUrl(customer);

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                leading: CircleAvatar(
                                  child: Text(
                                    customer.name.isNotEmpty
                                        ? customer.name[0].toUpperCase()
                                        : '?',
                                  ),
                                ),
                                title: Text(
                                  customer.shopName.isNotEmpty
                                      ? customer.shopName
                                      : customer.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),

                                // Customer details and permanent URL.
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      '${customer.name} • ${customer.contactNumber}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 7),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.link,
                                          size: 15,
                                          color: Colors.blue,
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: SelectableText(
                                            portalUrl,
                                            maxLines: 2,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                                trailing: Wrap(
                                  spacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Chip(
                                      label: Text(
                                        '₹${customer.creditLimit.toStringAsFixed(0)}',
                                      ),
                                    ),

                                    // Copy portal URL.
                                    IconButton(
                                      tooltip: 'Copy customer portal URL',
                                      onPressed: () =>
                                          _copyCustomerUrl(customer),
                                      icon: const Icon(
                                        Icons.copy,
                                        color: Colors.blue,
                                      ),
                                    ),

                                    // Edit customer.
                                    IconButton(
                                      tooltip: 'Edit customer',
                                      onPressed: () => _editCustomer(customer),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),

                                    // Activate / deactivate.
                                    PopupMenuButton<String>(
                                      onSelected: (value) {
                                        if (value == 'status') {
                                          _toggleStatus(customer);
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          value: 'status',
                                          child: Text(
                                            customer.active
                                                ? 'Deactivate'
                                                : 'Activate',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                onTap: () => _editCustomer(customer),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
