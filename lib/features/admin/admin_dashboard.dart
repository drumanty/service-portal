import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../customers/customers_screen.dart';
import 'customer_registration_approvals_screen.dart';
import 'admin_order_management_screen.dart';
import 'admin_customer_payments_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final List<String> _titles = [
    'Dashboard',
    'Customers',
    'Registration Requests',
    'Orders',
    'Credit Management',
    'Payments & Invoices',
    'Settings',
  ];

  final List<IconData> _icons = [
    Icons.dashboard_outlined,
    Icons.people_outline,
    Icons.how_to_reg_outlined,
    Icons.shopping_bag_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.receipt_long_outlined,
    Icons.settings_outlined,
  ];

  Widget _buildPage() {
    switch (_selectedIndex) {
      case 1:
        return const CustomersScreen();
      case 2:
        return const CustomerRegistrationApprovalsScreen();
      case 3:
        return const AdminOrderManagementScreen();
      case 4:
        return const _ComingSoonPage(
          title: 'Credit Management',
          icon: Icons.account_balance_wallet_outlined,
        );
      case 5:
        return const AdminCustomerPaymentsScreen();
      case 6:
        return const _ComingSoonPage(
          title: 'Settings',
          icon: Icons.settings_outlined,
        );
      default:
        return const _OverviewPage();
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 750;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: Text(
              _titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              const CircleAvatar(radius: 17, child: Icon(Icons.person_outline)),
              const SizedBox(width: 8),
              if (!isMobile)
                const Text(
                  'Administrator',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Logout',
                onPressed: _logout,
                icon: const Icon(Icons.logout),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Row(
            children: [
              if (!isMobile)
                NavigationRail(
                  extended: constraints.maxWidth >= 1100,
                  backgroundColor: Colors.white,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Icon(
                      Icons.business_rounded,
                      size: 32,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  destinations: List.generate(
                    _titles.length,
                    (index) => NavigationRailDestination(
                      icon: Icon(_icons[index]),
                      label: Text(_titles[index]),
                    ),
                  ),
                ),
              if (!isMobile) const VerticalDivider(width: 1),
              Expanded(child: _buildPage()),
            ],
          ),
          bottomNavigationBar: isMobile
              ? NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  labelBehavior:
                      NavigationDestinationLabelBehavior.onlyShowSelected,
                  destinations: List.generate(
                    _titles.length,
                    (index) => NavigationDestination(
                      icon: Icon(_icons[index]),
                      label: _titles[index],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Welcome to Service Portal Admin',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _ComingSoonPage extends StatelessWidget {
  final String title;
  final IconData icon;

  const _ComingSoonPage({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 65, color: Colors.blueGrey),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('This module is coming soon.'),
        ],
      ),
    );
  }
}
