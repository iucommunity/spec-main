class VenueModel {
  String id;
  String type;
  String title;
  String description;
  String phoneNumber;
  double averageRating;
  String email;
  int reviewAmount;
  String fullAddress;
  double latitude;
  double longitude;
  String websiteUrl;
  String instagramUrl;
  String tiktokUrl;
  List<String> imageUrls;
  double? pricePerEvent;
  double? pricePerPerson;
  int? capacity;
  String priceType;

  VenueModel(
      {this.id = "",
      required this.type,
      required this.title,
      required this.description,
      required this.fullAddress,
      required this.phoneNumber,
      required this.averageRating,
      required this.reviewAmount,
      required this.latitude,
      required this.longitude,
      required this.email,
      required this.websiteUrl,
      this.instagramUrl = '',
      this.tiktokUrl = '',
      this.pricePerEvent,
      this.pricePerPerson,
      this.capacity,
      this.priceType = 'perEvent',
      this.imageUrls = const []});
  factory VenueModel.fromMap(Map<String, dynamic> map, String id) {
    return VenueModel(
      id: id,
      type: map['type'] ?? '',
      title: map['title'],
      pricePerEvent: map['price_per_event']?.toDouble(),
      pricePerPerson: map['price_per_person']?.toDouble(),
      capacity: map['capacity']?.toInt(),
      priceType: map['price_type'] ?? 'perEvent',
      description: map['description'] ?? '',
      fullAddress: map['full_address'],
      phoneNumber: map['phone_number'],
      averageRating: map['average_rating'].toDouble(),
      reviewAmount: map['review_amount'],
      latitude: map['latitude'].toDouble(),
      longitude: map['longitude'].toDouble(),
      email: map['email'] ?? '',
      websiteUrl: map['website_url'] ?? '',
      instagramUrl: map['instagram_url'] ?? '',
      tiktokUrl: map['tiktok_url'] ?? '',
      imageUrls: List<String>.from(map['image_urls'] ?? []),
    );
  }
}
