import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/customer_model.dart';

class CustomerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _customers =>
      _firestore.collection('customers');

  Future<String> createCustomer(CustomerModel customer) async {
    final doc = _customers.doc();

    await doc.set(customer.toMap());

    return doc.id;
  }

  Stream<List<CustomerModel>> getCustomers() {
    return _customers.orderBy('createdAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return CustomerModel.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  Future<void> updateCustomer(
    String customerId,
    Map<String, dynamic> data,
  ) async {
    await _customers.doc(customerId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCreditLimit(String customerId, double newLimit) async {
    if (newLimit < 0) {
      throw ArgumentError('Credit limit cannot be negative.');
    }

    await _customers.doc(customerId).update({
      'creditLimit': newLimit,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateAccountStatus(String customerId, bool active) async {
    await _customers.doc(customerId).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
