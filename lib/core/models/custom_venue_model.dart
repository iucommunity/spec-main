import 'package:cloud_firestore/cloud_firestore.dart';

class CustomVenueModel {
  String id;
  String userId;
  Timestamp createdAt;
  String title;
  String address;
  String address1;
  String city;
  String state;
  String zipcode;
  double? latitude;
  double? longitude;
  String? fullyAddress;

  CustomVenueModel({
    this.id = "",
    required this.title,
    required this.address,
    required this.address1,
    required this.city,
    required this.state,
    required this.userId,
    required this.createdAt,
    required this.zipcode,
    this.latitude,
    this.longitude,
    this.fullyAddress,
  });

  factory CustomVenueModel.fromMap(Map<String, dynamic> map, String id) {
    return CustomVenueModel(
      id: id,
      userId: map['user_id'],
      createdAt: map['created_at'],
      title: map['title'],
      address: map['address'],
      address1: map['address1'],
      city: map['city'],
      state: map['state'],
      zipcode: map['zip_code'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      fullyAddress: map['full_address'],
    );
  }
}
