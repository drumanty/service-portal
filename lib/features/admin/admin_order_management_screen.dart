import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../services/cloudinary_service.dart';

class AdminOrderManagementScreen extends StatefulWidget {
  const AdminOrderManagementScreen({super.key});

  @override
  State<AdminOrderManagementScreen> createState() =>
      _AdminOrderManagementScreenState();
}

class _AdminOrderManagementScreenState
    extends State<AdminOrderManagementScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'all';

  final Set<String> _updatingOrders = {};
  final Set<String> _uploadingQrOrders = {};
  final Set<String> _uploadingInvoiceOrders = {};

  static const List<Map<String, String>> _statuses = [
    {'value': 'awaiting_due_clearance', 'label': 'Awaiting Due Clearance'},
    {'value': 'pending_sales_review', 'label': 'Pending Sales Review'},
    {
      'value': 'approved_pending_booking',
      'label': 'Approved - Booking Payment',
    },
    {
      'value': 'booking_payment_verification',
      'label': 'Booking Payment Verification',
    },
    {'value': 'processing', 'label': 'Processing'},
    {'value': 'packaging', 'label': 'Packaging'},
    {'value': 'shifted_to_transport', 'label': 'Shifted to Transport'},
    {'value': 'reached_destination', 'label': 'Reached Destination'},
    {'value': 'delivered', 'label': 'Delivered'},
    {'value': 'rejected', 'label': 'Rejected'},
  ];

  final List<Map<String, String>> _filters = [
    {'value': 'all', 'label': 'All Orders'},
    {'value': 'awaiting_due_clearance', 'label': 'Due Clearance'},
    {'value': 'pending_sales_review', 'label': 'Sales Review'},
    {'value': 'approved_pending_booking', 'label': 'Booking Payment'},
    {'value': 'processing', 'label': 'Processing'},
    {'value': 'packaging', 'label': 'Packaging'},
    {'value': 'shifted_to_transport', 'label': 'In Transport'},
    {'value': 'reached_destination', 'label': 'Reached Destination'},
    {'value': 'delivered', 'label': 'Delivered'},
    {'value': 'rejected', 'label': 'Rejected'},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _statusLabel(String status) {
    for (final item in _statuses) {
      if (item['value'] == status) return item['label']!;
    }
    return status.isEmpty ? 'Unknown' : status;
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

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _uploadOrderImage({
    required String orderId,
    required bool isInvoice,
  }) async {
    final uploadingSet = isInvoice
        ? _uploadingInvoiceOrders
        : _uploadingQrOrders;

    if (uploadingSet.contains(orderId)) return;

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final imageBytes = file.bytes;

      if (imageBytes == null || imageBytes.isEmpty) {
        _showMessage('Unable to read the selected image.', isError: true);
        return;
      }

      const maxFileSize = 5 * 1024 * 1024;

      if (imageBytes.length > maxFileSize) {
        _showMessage(
          'Please select an image smaller than 5 MB.',
          isError: true,
        );
        return;
      }

      final extension = file.extension?.toLowerCase() ?? '';
      const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

      if (!allowedExtensions.contains(extension)) {
        _showMessage(
          'Please select a JPG, JPEG, PNG or WEBP image.',
          isError: true,
        );
        return;
      }

      setState(() {
        uploadingSet.add(orderId);
      });

      final imageUrl = isInvoice
          ? await CloudinaryService.uploadInvoiceImage(
              imageBytes: imageBytes,
              fileName: file.name,
            )
          : await CloudinaryService.uploadQrImage(
              imageBytes: imageBytes,
              fileName: file.name,
            );

      final fieldName = isInvoice ? 'invoiceUrl' : 'paymentQrUrl';
      final fileNameField = isInvoice ? 'invoiceFileName' : 'paymentQrFileName';
      final uploadedAtField = isInvoice
          ? 'invoiceUploadedAt'
          : 'paymentQrUploadedAt';

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
            fieldName: imageUrl,
            fileNameField: file.name,
            uploadedAtField: FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      _showMessage(
        isInvoice
            ? 'Invoice image uploaded successfully.'
            : 'Payment QR uploaded successfully.',
      );
    } catch (e) {
      _showMessage('Image upload failed: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          uploadingSet.remove(orderId);
        });
      }
    }
  }

  Future<void> _setRemainingPaymentAmount(
    String orderId, {
    dynamic currentAmount,
  }) async {
    final controller = TextEditingController(
      text: currentAmount is num ? currentAmount.toStringAsFixed(2) : '',
    );

    try {
      final enteredAmount = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            currentAmount is num
                ? 'Edit Remaining Payment'
                : 'Set Remaining Payment',
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Remaining payment amount',
              hintText: 'Enter remaining amount',
              prefixText: '₹ ',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('Save Amount'),
            ),
          ],
        ),
      );

      if (enteredAmount == null || !mounted) return;

      final amount = double.tryParse(enteredAmount.replaceAll(',', '').trim());

      if (amount == null || !amount.isFinite || amount <= 0) {
        _showMessage(
          'Please enter a valid remaining amount greater than zero.',
          isError: true,
        );
        return;
      }

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
            'remainingPaymentAmount': amount,
            'remainingPaymentAmountUpdatedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      _showMessage('Remaining payment amount saved successfully.');
    } catch (e) {
      _showMessage(
        'Unable to save remaining payment amount: $e',
        isError: true,
      );
    } finally {
      controller.dispose();
    }
  }

  Widget _buildRemainingPaymentSection(
    String orderId,
    Map<String, dynamic> data,
  ) {
    final amount = data['remainingPaymentAmount'];
    final hasAmount = amount is num;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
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
                  'Remaining Payment Amount',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasAmount ? '₹${amount.toStringAsFixed(2)}' : 'Not entered yet',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  _setRemainingPaymentAmount(orderId, currentAmount: amount),
              icon: Icon(hasAmount ? Icons.edit_outlined : Icons.add),
              label: Text(
                hasAmount ? 'Edit Remaining Amount' : 'Set Remaining Amount',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(String orderId, String newStatus) async {
    if (_updatingOrders.contains(orderId)) return;

    setState(() {
      _updatingOrders.add(orderId);
    });

    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update(
        {'status': newStatus, 'updatedAt': FieldValue.serverTimestamp()},
      );

      _showMessage('Order status updated to ${_statusLabel(newStatus)}');
    } catch (e) {
      _showMessage('Unable to update order: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _updatingOrders.remove(orderId);
        });
      }
    }
  }

  Future<void> _confirmStatusChange(
    String orderId,
    String currentStatus,
    String newStatus,
  ) async {
    if (newStatus == currentStatus) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Status Update'),
        content: Text(
          'Change order status from '
          '${_statusLabel(currentStatus)} to '
          '${_statusLabel(newStatus)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _updateStatus(orderId, newStatus);
    }
  }

  Widget _buildImagePreview(String url, String label) {
    if (url.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No $label uploaded yet.',
          style: const TextStyle(color: Colors.grey, fontSize: 13),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Image.network(
          url,
          height: 145,
          width: 180,
          fit: BoxFit.contain,
          errorBuilder: (_, error, stackTrace) {
            return const SizedBox(
              height: 100,
              child: Center(child: Text('Unable to load image.')),
            );
          },
        ),
      ),
    );
  }

  Widget _buildImageUploadSection({
    required String orderId,
    required Map<String, dynamic> data,
    required bool isInvoice,
  }) {
    final imageUrl =
        data[isInvoice ? 'invoiceUrl' : 'paymentQrUrl']?.toString() ?? '';

    final uploadingSet = isInvoice
        ? _uploadingInvoiceOrders
        : _uploadingQrOrders;

    final isUploading = uploadingSet.contains(orderId);
    final title = isInvoice ? 'Invoice Image' : 'Payment QR';

    return Container(
      width: double.infinity,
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
              Icon(isInvoice ? Icons.receipt_long : Icons.qr_code_2),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (imageUrl.isNotEmpty)
                const Icon(Icons.check_circle, color: Colors.green, size: 19),
            ],
          ),
          _buildImagePreview(imageUrl, title),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isUploading
                  ? null
                  : () => _uploadOrderImage(
                      orderId: orderId,
                      isInvoice: isInvoice,
                    ),
              icon: isUploading
                  ? const SizedBox(
                      height: 17,
                      width: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      imageUrl.isEmpty
                          ? Icons.upload_file
                          : Icons.edit_outlined,
                    ),
              label: Text(
                isUploading
                    ? 'Uploading...'
                    : imageUrl.isEmpty
                    ? 'Upload $title'
                    : 'Replace $title',
              ),
            ),
          ),
          if (isUploading) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }

  Future<void> _showOrderDetails(
    String orderId,
    Map<String, dynamic> data,
  ) async {
    final estimate = data['estimateNumber']?.toString() ?? 'Not provided';
    final customer = data['customerName']?.toString() ?? 'Unknown Customer';
    final shop = data['shopName']?.toString() ?? '';
    final transport = data['transportName']?.toString() ?? 'Not provided';
    final address = data['transportAddress']?.toString() ?? 'Not provided';
    final contact = data['transportContact']?.toString() ?? 'Not provided';
    final remarks = data['remarks']?.toString() ?? '';
    final status = data['status']?.toString() ?? 'submitted';
    final creditUsage = data['creditUsage']?.toString() ?? 'none';
    final requestedCredit = data['requestedCreditAmount'];
    final advancePayment = data['advancePayment'] == true;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Order Details'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailRow('Estimate Number', estimate),
                _DetailRow('Customer', customer),
                _DetailRow('Shop', shop),
                _DetailRow('Transport Name', transport),
                _DetailRow('Transport Address', address),
                _DetailRow('Transport Contact', contact),
                _DetailRow('Credit Usage', creditUsage),
                _DetailRow(
                  'Requested Credit',
                  requestedCredit is num
                      ? '₹${requestedCredit.toStringAsFixed(2)}'
                      : 'Not specified',
                ),
                _DetailRow('Advance Payment', advancePayment ? 'Yes' : 'No'),
                _DetailRow(
                  'Remaining Payment Amount',
                  data['remainingPaymentAmount'] is num
                      ? '₹${(data['remainingPaymentAmount'] as num).toStringAsFixed(2)}'
                      : 'Not set',
                ),
                _DetailRow('Status', _statusLabel(status)),
                _DetailRow('Submitted', _formatDate(data['createdAt'])),
                if (remarks.trim().isNotEmpty) _DetailRow('Remarks', remarks),
                const Divider(height: 24),
                const Text(
                  'Payment QR',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                _buildImagePreview(
                  data['paymentQrUrl']?.toString() ?? '',
                  'Payment QR',
                ),
                const Divider(height: 24),
                const Text(
                  'Invoice Image',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                _buildImagePreview(
                  data['invoiceUrl']?.toString() ?? '',
                  'Invoice Image',
                ),
                const SizedBox(height: 12),
                Text(
                  'Order ID: $orderId',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusActions(String orderId, String currentStatus) {
    final isUpdating = _updatingOrders.contains(orderId);

    final knownStatus = _statuses.any((item) => item['value'] == currentStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Change Order Status',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: knownStatus ? currentStatus : null,
          isExpanded: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.sync_alt),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          hint: Text(
            knownStatus ? 'Select status' : 'Unknown status: $currentStatus',
          ),
          items: _statuses.map((item) {
            return DropdownMenuItem<String>(
              value: item['value'],
              child: Text(item['label']!, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: isUpdating
              ? null
              : (newStatus) {
                  if (newStatus == null || newStatus == currentStatus) return;

                  _confirmStatusChange(orderId, currentStatus, newStatus);
                },
        ),
        if (isUpdating) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
          const SizedBox(height: 4),
          const Text(
            'Updating order status...',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ],
    );
  }

  Widget _buildOrderCard(String orderId, Map<String, dynamic> data) {
    final estimate = data['estimateNumber']?.toString() ?? 'Not provided';
    final customer = data['customerName']?.toString() ?? 'Unknown Customer';
    final shop = data['shopName']?.toString() ?? '';
    final status = data['status']?.toString() ?? 'submitted';
    final transport = data['transportName']?.toString() ?? 'Not provided';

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
                const Icon(Icons.receipt_long_outlined),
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
                IconButton(
                  tooltip: 'View Details',
                  onPressed: () => _showOrderDetails(orderId, data),
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(customer, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (shop.isNotEmpty) Text(shop),
            const SizedBox(height: 6),
            Text('Transport: $transport'),
            Text(
              'Submitted: ${_formatDate(data['createdAt'])}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _statusLabel(status),
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
            if (status == 'reached_destination') ...[
              const SizedBox(height: 16),
              _buildRemainingPaymentSection(orderId, data),
            ],
            const SizedBox(height: 12),
            _buildImageUploadSection(
              orderId: orderId,
              data: data,
              isInvoice: false,
            ),
            const SizedBox(height: 12),
            _buildImageUploadSection(
              orderId: orderId,
              data: data,
              isInvoice: true,
            ),
            const SizedBox(height: 16),
            _buildStatusActions(orderId, status),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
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

          final aTime = aDate is Timestamp ? aDate.millisecondsSinceEpoch : 0;
          final bTime = bDate is Timestamp ? bDate.millisecondsSinceEpoch : 0;

          return bTime.compareTo(aTime);
        });

        final query = _searchController.text.trim().toLowerCase();

        final filteredOrders = orders.where((doc) {
          final data = doc.data();
          final status = data['status']?.toString() ?? '';

          final matchesStatus =
              _selectedStatus == 'all' || status == _selectedStatus;

          final customer = data['customerName']?.toString().toLowerCase() ?? '';
          final estimate =
              data['estimateNumber']?.toString().toLowerCase() ?? '';

          final matchesSearch =
              query.isEmpty ||
              customer.contains(query) ||
              estimate.contains(query);

          return matchesStatus && matchesSearch;
        }).toList();

        final counts = <String, int>{};

        for (final doc in orders) {
          final status = doc.data()['status']?.toString() ?? '';
          counts[status] = (counts[status] ?? 0) + 1;
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _SummaryCard(
                        title: 'Total Orders',
                        count: orders.length,
                        icon: Icons.shopping_bag_outlined,
                      ),
                      _SummaryCard(
                        title: 'Due Clearance',
                        count: counts['awaiting_due_clearance'] ?? 0,
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                      _SummaryCard(
                        title: 'Sales Review',
                        count: counts['pending_sales_review'] ?? 0,
                        icon: Icons.fact_check_outlined,
                      ),
                      _SummaryCard(
                        title: 'In Progress',
                        count:
                            (counts['processing'] ?? 0) +
                            (counts['packaging'] ?? 0) +
                            (counts['shifted_to_transport'] ?? 0),
                        icon: Icons.local_shipping_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search customer or estimate number...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((filter) {
                        final selected = _selectedStatus == filter['value'];

                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(filter['label']!),
                            selected: selected,
                            onSelected: (_) {
                              setState(() {
                                _selectedStatus = filter['value']!;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: filteredOrders.isEmpty
                  ? const Center(child: Text('No matching orders found.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: filteredOrders.length,
                      itemBuilder: (context, index) {
                        final doc = filteredOrders[index];
                        return _buildOrderCard(doc.id, doc.data());
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.count,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 175,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, size: 26, color: Colors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count.toString(),
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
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
