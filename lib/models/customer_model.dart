import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerModel {
  final String id;
  final String name;
  final String shopName;
  final String address;
  final String contactNumber;
  final String email;
  final double creditLimit;
  final bool active;
  final String? authUid;
  final DateTime? createdAt;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.shopName,
    required this.address,
    required this.contactNumber,
    this.email = '',
    required this.creditLimit,
    this.active = true,
    this.authUid,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'shopName': shopName,
      'address': address,
      'contactNumber': contactNumber,
      'email': email,
      'creditLimit': creditLimit,
      'active': active,
      'authUid': authUid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory CustomerModel.fromMap(String id, Map<String, dynamic> map) {
    return CustomerModel(
      id: id,
      name: map['name'] ?? '',
      shopName: map['shopName'] ?? '',
      address: map['address'] ?? '',
      contactNumber: map['contactNumber'] ?? '',
      email: map['email'] ?? '',
      creditLimit: (map['creditLimit'] as num?)?.toDouble() ?? 0,
      active: map['active'] ?? true,
      authUid: map['authUid'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
