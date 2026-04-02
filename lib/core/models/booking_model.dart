import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  String id;
  String vendorId;
  String customerId;
  String eventId;
  String listingId;
  String listingType;
  String listingTitle;
  double price;
  double commissionAmount;
  double vendorPayout;
  String status; // "pending", "confirmed", "completed", "cancelled"
  String? paymentIntentId;
  String? notes;
  Timestamp? eventDate;
  int? persons;
  Timestamp? createdAt;
  Timestamp? updatedAt;

  BookingModel({
    this.id = '',
    required this.vendorId,
    required this.customerId,
    required this.eventId,
    required this.listingId,
    required this.listingType,
    required this.listingTitle,
    required this.price,
    required this.commissionAmount,
    required this.vendorPayout,
    this.status = 'pending',
    this.paymentIntentId,
    this.notes,
    this.eventDate,
    this.persons,
    this.createdAt,
    this.updatedAt,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map, String id) {
    return BookingModel(
      id: id,
      vendorId: map['vendor_id'] ?? '',
      customerId: map['customer_id'] ?? '',
      eventId: map['event_id'] ?? '',
      listingId: map['listing_id'] ?? '',
      listingType: map['listing_type'] ?? '',
      listingTitle: map['listing_title'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      commissionAmount: (map['commission_amount'] ?? 0).toDouble(),
      vendorPayout: (map['vendor_payout'] ?? 0).toDouble(),
      status: map['status'] ?? 'pending',
      paymentIntentId: map['payment_intent_id'],
      notes: map['notes'],
      eventDate: map['event_date'],
      persons: map['persons'],
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vendor_id': vendorId,
      'customer_id': customerId,
      'event_id': eventId,
      'listing_id': listingId,
      'listing_type': listingType,
      'listing_title': listingTitle,
      'price': price,
      'commission_amount': commissionAmount,
      'vendor_payout': vendorPayout,
      'status': status,
      if (paymentIntentId != null) 'payment_intent_id': paymentIntentId,
      if (notes != null) 'notes': notes,
      if (eventDate != null) 'event_date': eventDate,
      if (persons != null) 'persons': persons,
      'created_at': createdAt ?? FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
