import 'package:cloud_firestore/cloud_firestore.dart';

class VendorProfileModel {
  String businessName;
  String phone;
  String email;
  String address;
  String city;
  String state;
  String country;
  String category; // "catering", "venue", "decoration"
  double commissionRate;
  String status; // "pending", "verified"
  Timestamp? createdAt;

  VendorProfileModel({
    required this.businessName,
    required this.phone,
    required this.email,
    required this.address,
    required this.city,
    required this.state,
    required this.country,
    required this.category,
    this.commissionRate = 0.05,
    this.status = 'pending',
    this.createdAt,
  });

  factory VendorProfileModel.fromMap(Map<String, dynamic> map) {
    return VendorProfileModel(
      businessName: map['business_name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      address: map['address'] ?? '',
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      country: map['country'] ?? '',
      category: map['category'] ?? '',
      commissionRate: (map['commission_rate'] ?? 0.05).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'business_name': businessName,
      'phone': phone,
      'email': email,
      'address': address,
      'city': city,
      'state': state,
      'country': country,
      'category': category,
      'commission_rate': commissionRate,
      'status': status,
      'created_at': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}
