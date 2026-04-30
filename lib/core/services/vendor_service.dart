import 'package:cloud_functions/cloud_functions.dart';

class VendorService {
  static Future<void> createVendorProfile({
    required String businessName,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String country,
    required String category,
  }) async {
    await FirebaseFunctions.instance
        .httpsCallable('createVendorProfile')
        .call({
      'business_name': businessName,
      'phone': phone,
      'email': email,
      'address': address,
      'city': city,
      'state': state,
      'country': country,
      'category': category,
    });
  }

  static Future<String> createVendorListing({
    required String title,
    required String description,
    required List<String> imageUrls,
    /// 'perPerson' | 'perEvent' | 'both'
    required String priceType,
    /// Required when priceType is 'perPerson' or 'both'.
    double? pricePerPerson,
    /// Required when priceType is 'perEvent' or 'both'.
    double? pricePerEvent,
    required String phoneNumber,
    required String email,
    required String address,
    required String city,
    required String state,
    required String zipCode,
    required String fullAddress,
    required double latitude,
    required double longitude,
    String availability = '',
    int? capacity,
    String? websiteUrl,
    String? instagramUrl,
    String? tiktokUrl,
    String? listingType,
  }) async {
    // Pick the legacy single-price field based on the model. For "both" we
    // default the legacy field to the per-event price; older clients that
    // only read `price` will see the per-event option.
    final legacyPrice = priceType == 'perPerson'
        ? pricePerPerson
        : pricePerEvent;

    final data = <String, dynamic>{
      'title': title,
      'description': description,
      'image_urls': imageUrls,
      'price_type': priceType,
      // `price` is kept populated for backward compat with views that read it.
      if (legacyPrice != null) 'price': legacyPrice,
      if (pricePerPerson != null) 'price_per_person': pricePerPerson,
      if (pricePerEvent != null) 'price_per_event': pricePerEvent,
      'phone_number': phoneNumber,
      'email': email,
      'address': address,
      'city': city,
      'state': state,
      'zip_code': zipCode,
      'full_address': fullAddress,
      'latitude': latitude,
      'longitude': longitude,
      'availability': availability,
    };
    if (capacity != null) data['capacity'] = capacity;
    if (websiteUrl != null && websiteUrl.isNotEmpty) {
      data['website_url'] = websiteUrl;
    }
    if (instagramUrl != null && instagramUrl.isNotEmpty) {
      data['instagram_url'] = instagramUrl;
    }
    if (tiktokUrl != null && tiktokUrl.isNotEmpty) {
      data['tiktok_url'] = tiktokUrl;
    }
    if (listingType != null && listingType.isNotEmpty) {
      data['listing_type'] = listingType;
    }

    final result = await FirebaseFunctions.instance
        .httpsCallable('createVendorListing')
        .call(data);
    return result.data['listing_id'] as String;
  }

  static Future<void> updateVendorListing({
    required String listingId,
    required Map<String, dynamic> updates,
  }) async {
    await FirebaseFunctions.instance
        .httpsCallable('updateVendorListing')
        .call({'listing_id': listingId, ...updates});
  }

  static Future<void> deleteVendorListing(String listingId) async {
    await FirebaseFunctions.instance
        .httpsCallable('deleteVendorListing')
        .call({'listing_id': listingId});
  }

  static Future<String> createBooking({
    required String vendorId,
    required String eventId,
    required String listingId,
    required String listingType,
    required String listingTitle,
    required double price,
    double? proposedPrice,
    String? notes,
    int? eventDateSeconds,
    int? eventEndDateSeconds,
    int? persons,
  }) async {
    final data = <String, dynamic>{
      'vendor_id': vendorId,
      'event_id': eventId,
      'listing_id': listingId,
      'listing_type': listingType,
      'listing_title': listingTitle,
      'price': price,
    };
    if (proposedPrice != null) data['proposed_price'] = proposedPrice;
    if (notes != null && notes.isNotEmpty) data['notes'] = notes;
    if (eventDateSeconds != null) data['event_date'] = eventDateSeconds;
    if (eventEndDateSeconds != null) data['event_end_date'] = eventEndDateSeconds;
    if (persons != null) data['persons'] = persons;

    final result = await FirebaseFunctions.instance
        .httpsCallable('createBooking')
        .call(data);
    return result.data['booking_id'] as String;
  }

  static Future<Map<String, dynamic>> respondToBooking({
    required String bookingId,
    required bool accept,
    String? message,
  }) async {
    final data = <String, dynamic>{
      'booking_id': bookingId,
      'accept': accept,
    };
    if (message != null && message.isNotEmpty) {
      data['message'] = message;
    }
    final result = await FirebaseFunctions.instance
        .httpsCallable('respondToBooking')
        .call(data);
    return Map<String, dynamic>.from(result.data);
  }

  static Future<String> getStripeOnboardingLink() async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('getOnboardingLink')
        .call();
    return result.data as String;
  }

  static Future<String> getStripeDashboardLink() async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('getLoginLink')
        .call();
    return result.data as String;
  }

  static Future<Map<String, dynamic>> getBookingPaymentSheet({
    required String bookingId,
  }) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('getBookingPaymentSheet')
        .call({'booking_id': bookingId});
    return Map<String, dynamic>.from(result.data);
  }

  static Future<void> completeBookingPayment({
    required String bookingId,
  }) async {
    await FirebaseFunctions.instance
        .httpsCallable('completeBookingPayment')
        .call({'booking_id': bookingId});
  }
}
