import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomerRegistrationApprovalsScreen extends StatefulWidget {
  const CustomerRegistrationApprovalsScreen({super.key});

  @override
  State<CustomerRegistrationApprovalsScreen> createState() =>
      _CustomerRegistrationApprovalsScreenState();
}

class _CustomerRegistrationApprovalsScreenState
    extends State<CustomerRegistrationApprovalsScreen> {
  final Set<String> _processing = {};

  CollectionReference<Map<String, dynamic>> get _requests =>
      FirebaseFirestore.instance.collection('customer_registrations');

  Future<void> _approveRequest(String uid, Map<String, dynamic> request) async {
    if (_processing.contains(uid)) return;

    setState(() => _processing.add(uid));

    try {
      final adminUid = FirebaseAuth.instance.currentUser?.uid;
      if (adminUid == null) {
        throw Exception('Your admin session has expired. Please log in again.');
      }

      final customerId = request['customerId']?.toString();
      final requestEmail = request['email']?.toString().trim().toLowerCase();

      if (customerId == null ||
          customerId.isEmpty ||
          requestEmail == null ||
          requestEmail.isEmpty) {
        throw Exception(
          'The registration request is missing required details.',
        );
      }

      final requestRef = _requests.doc(uid);
      final customerRef = FirebaseFirestore.instance
          .collection('customers')
          .doc(customerId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final requestSnapshot = await transaction.get(requestRef);

        if (!requestSnapshot.exists) {
          throw Exception('This registration request no longer exists.');
        }

        final latestRequest = requestSnapshot.data()!;
        final currentStatus = latestRequest['status']?.toString();

        if (currentStatus != null && currentStatus != 'pending') {
          throw Exception('This request has already been reviewed.');
        }

        final customerSnapshot = await transaction.get(customerRef);

        if (!customerSnapshot.exists) {
          throw Exception('The linked customer record was not found.');
        }

        final customer = customerSnapshot.data()!;
        final customerEmail = customer['email']
            ?.toString()
            .trim()
            .toLowerCase();

        if (customerEmail != requestEmail) {
          throw Exception(
            'The registration email does not match the customer record.',
          );
        }

        if (customer['active'] == false) {
          throw Exception('This customer account is inactive.');
        }

        final existingUid = customer['authUid']?.toString();

        if (existingUid != null &&
            existingUid.isNotEmpty &&
            existingUid != uid) {
          throw Exception(
            'This customer is already linked to another Firebase account.',
          );
        }

        transaction.update(customerRef, {
          'authUid': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(requestRef, {
          'status': 'approved',
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': adminUid,
        });
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer registration approved successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Approval failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processing.remove(uid));
      }
    }
  }

  Future<void> _rejectRequest(String uid) async {
    if (_processing.contains(uid)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject registration?'),
        content: const Text(
          'Are you sure you want to reject this customer registration request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing.add(uid));

    try {
      final adminUid = FirebaseAuth.instance.currentUser?.uid;
      if (adminUid == null) {
        throw Exception('Your admin session has expired. Please log in again.');
      }

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final ref = _requests.doc(uid);
        final snapshot = await transaction.get(ref);

        if (!snapshot.exists) {
          throw Exception('This registration request no longer exists.');
        }

        final status = snapshot.data()?['status']?.toString();

        if (status != null && status != 'pending') {
          throw Exception('This request has already been reviewed.');
        }

        transaction.update(ref, {
          'status': 'rejected',
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': adminUid,
        });
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration request rejected.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Rejection failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processing.remove(uid));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _requests.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load registration requests.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data?.docs ?? [];

        final pendingRequests = documents.where((doc) {
          final status = doc.data()['status']?.toString();
          return status == null || status == 'pending';
        }).toList();

        if (pendingRequests.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 64,
                    color: Colors.green.shade400,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No Pending Registrations',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'New customer registration requests will appear here.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Pending Requests (${pendingRequests.length})',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...pendingRequests.map((doc) {
              final data = doc.data();
              final uid = doc.id;
              final email = data['email']?.toString() ?? 'No email';
              final customerId = data['customerId']?.toString() ?? 'Unknown';
              final isProcessing = _processing.contains(uid);

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(child: Icon(Icons.person_outline)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              email,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const Chip(
                            label: Text('Pending'),
                            avatar: Icon(Icons.pending_outlined, size: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SelectableText('Customer ID: $customerId'),
                      const SizedBox(height: 6),
                      SelectableText('Firebase UID: $uid'),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: isProcessing
                                ? null
                                : () => _approveRequest(uid, data),
                            icon: isProcessing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check_circle_outline),
                            label: const Text('Approve'),
                          ),
                          OutlinedButton.icon(
                            onPressed: isProcessing
                                ? null
                                : () => _rejectRequest(uid),
                            icon: const Icon(Icons.close),
                            label: const Text('Reject'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
