import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomerOrdersScreen extends StatelessWidget {
  final String customerId;

  const CustomerOrdersScreen({super.key, required this.customerId});

  String _statusLabel(String status) {
    switch (status) {
      case 'awaiting_due_clearance':
        return 'Clear Your Previous Dues';
      case 'pending_sales_review':
        return 'Waiting for Sales Approval';
      case 'approved_pending_booking':
        return 'Pay 5% Booking Money';
      case 'booking_payment_verification':
        return 'Booking Payment Verification';
      case 'processing':
        return 'Processing';
      case 'packaging':
        return 'Packaging';
      case 'shifted_to_transport':
        return 'Shifted to Transport';
      case 'reached_destination':
        return 'Reached Your Destination';
      case 'delivered':
        return 'Delivered';
      case 'rejected':
        return 'Order Rejected';
      default:
        return 'Order Submitted';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'awaiting_due_clearance':
      case 'approved_pending_booking':
      case 'booking_payment_verification':
        return Colors.orange;
      case 'pending_sales_review':
      case 'processing':
      case 'packaging':
      case 'shifted_to_transport':
        return Colors.blue;
      case 'reached_destination':
      case 'delivered':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is! Timestamp) return 'Date pending';

    final date = timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  void _showImagePreview(
    BuildContext context, {
    required String imageUrl,
    required String title,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;

                        return const SizedBox(
                          height: 250,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox(
                          height: 200,
                          child: Center(child: Text('Unable to load image.')),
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

  Widget _buildImageSection(
    BuildContext context, {
    required String title,
    required String imageUrl,
    required IconData icon,
  }) {
    if (imageUrl.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 21),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const Icon(Icons.check_circle, color: Colors.green, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () =>
                _showImagePreview(context, imageUrl: imageUrl, title: title),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 120, maxHeight: 190),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.network(
                imageUrl,
                height: 160,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return const SizedBox(
                    height: 150,
                    child: Center(child: CircularProgressIndicator()),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return const SizedBox(
                    height: 120,
                    child: Center(child: Text('Unable to load image.')),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.zoom_in, size: 16, color: Colors.blue),
              SizedBox(width: 5),
              Text(
                'Tap image to view larger',
                style: TextStyle(color: Colors.blue, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRemainingPaymentSection(Map<String, dynamic> data) {
    final amount = data['remainingPaymentAmount'];
    final hasAmount = amount is num;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blueGrey.withValues(alpha: 0.04),
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.currency_rupee, size: 21),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Remaining Payment',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasAmount
                ? '₹${amount.toStringAsFixed(2)}'
                : 'Amount will be updated by admin',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Scan the payment QR below using your UPI app to pay this amount.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final estimate = data['estimateNumber']?.toString() ?? 'Not provided';
    final transport = data['transportName']?.toString() ?? 'Not provided';
    final status = data['status']?.toString() ?? 'submitted';
    final paymentQrUrl = data['paymentQrUrl']?.toString() ?? '';
    final invoiceUrl = data['invoiceUrl']?.toString() ?? '';

    final color = _statusColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    estimate,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Transport: $transport'),
            const SizedBox(height: 6),
            Text(
              'Submitted: ${_formatDate(data['createdAt'])}',
              style: const TextStyle(color: Colors.grey),
            ),
            const Divider(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 9, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _statusLabel(status),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Show the final balance only after the order reaches its destination.
            if (status == 'reached_destination')
              _buildRemainingPaymentSection(data),

            // Payment QR uploaded by admin.
            _buildImageSection(
              context,
              title: 'Payment QR',
              imageUrl: paymentQrUrl,
              icon: Icons.qr_code_2,
            ),

            // Invoice image uploaded by admin.
            _buildImageSection(
              context,
              title: 'Invoice',
              imageUrl: invoiceUrl,
              icon: Icons.receipt_long_outlined,
            ),

            if (data['remarks'] != null &&
                data['remarks'].toString().trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Remarks: ${data['remarks']}',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Dashboard',
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text('My Orders'),
      ),
      body: user == null
          ? const Center(child: Text('Please log in to view your orders.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('customerUid', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Unable to load orders.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final orders = snapshot.data?.docs.toList() ?? [];

                orders.sort((a, b) {
                  final aDate = a.data()['createdAt'];
                  final bDate = b.data()['createdAt'];

                  final aTime = aDate is Timestamp
                      ? aDate.millisecondsSinceEpoch
                      : 0;

                  final bTime = bDate is Timestamp
                      ? bDate.millisecondsSinceEpoch
                      : 0;

                  return bTime.compareTo(aTime);
                });

                if (orders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shopping_bag_outlined,
                            size: 65,
                            color: Colors.blueGrey.shade300,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No Orders Yet',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Your submitted order requests will appear here.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'My Orders (${orders.length})',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...orders.map((doc) => _buildOrderCard(context, doc)),
                  ],
                );
              },
            ),
    );
  }
}
