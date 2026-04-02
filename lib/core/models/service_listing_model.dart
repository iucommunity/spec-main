import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceListingModel {
  String id;
  String vendorId;
  String listingType; // "venue", "catering", "decoration"
  String title;
  String description;
  List<String> imageUrls;
  String availability;
  String priceType; // "perPerson" or "perEvent"
  double price;
  int? capacity;
  String? websiteUrl;
  String? instagramUrl;
  String? tiktokUrl;
  String phoneNumber;
  String email;
  String fullAddress;
  double latitude;
  double longitude;
  double averageRating;
  int reviewAmount;
  Timestamp? createdAt;

  ServiceListingModel({
    this.id = '',
    required this.vendorId,
    required this.listingType,
    required this.title,
    required this.description,
    required this.imageUrls,
    this.availability = '',
    required this.priceType,
    required this.price,
    this.capacity,
    this.websiteUrl,
    this.instagramUrl,
    this.tiktokUrl,
    required this.phoneNumber,
    required this.email,
    required this.fullAddress,
    required this.latitude,
    required this.longitude,
    this.averageRating = 0,
    this.reviewAmount = 0,
    this.createdAt,
  });

  factory ServiceListingModel.fromMap(Map<String, dynamic> map, String id) {
    return ServiceListingModel(
      id: id,
      vendorId: map['vendor_id'] ?? '',
      listingType: map['listing_type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      imageUrls: List<String>.from(map['image_urls'] ?? []),
      availability: map['availability'] ?? '',
      priceType: map['price_type'] ?? 'perEvent',
      price: (map['price'] ?? map['price_per_event'] ?? map['price_per_person'] ?? 0).toDouble(),
      capacity: map['capacity'],
      websiteUrl: map['website_url'],
      instagramUrl: map['instagram_url'],
      tiktokUrl: map['tiktok_url'],
      phoneNumber: map['phone_number'] ?? '',
      email: map['email'] ?? '',
      fullAddress: map['full_address'] ?? '',
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
      averageRating: (map['average_rating'] ?? 0).toDouble(),
      reviewAmount: map['review_amount'] ?? 0,
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vendor_id': vendorId,
      'listing_type': listingType,
      'title': title,
      'description': description,
      'image_urls': imageUrls,
      'availability': availability,
      'price_type': priceType,
      if (priceType == 'perPerson') 'price_per_person': price,
      if (priceType == 'perEvent') 'price_per_event': price,
      'price': price,
      if (capacity != null) 'capacity': capacity,
      'website_url': websiteUrl ?? '',
      'instagram_url': instagramUrl ?? '',
      'tiktok_url': tiktokUrl ?? '',
      'phone_number': phoneNumber,
      'email': email,
      'full_address': fullAddress,
      'latitude': latitude,
      'longitude': longitude,
      'average_rating': averageRating,
      'review_amount': reviewAmount,
      'type': listingType,
    };
  }
}
