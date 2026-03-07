class CateringModel {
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
  List<String> imageUrls;
  double? pricePerPerson;
  double? pricePerEvent;
  String priceType;

  CateringModel(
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
      this.pricePerPerson,
      this.pricePerEvent,
      this.priceType = 'perPerson',
      this.imageUrls = const []});
  factory CateringModel.fromMap(Map<String, dynamic> map, String id) {
    return CateringModel(
      id: id,
      type: map['type'] ?? '',
      title: map['title'],
      pricePerPerson: (map['price_per_person'] ?? map['price'])?.toDouble(),
      pricePerEvent: map['price_per_event']?.toDouble(),
      priceType: map['price_type'] ?? 'perPerson',
      description: map['description'] ?? '',
      fullAddress: map['full_address'],
      phoneNumber: map['phone_number'],
      averageRating: map['average_rating'].toDouble(),
      reviewAmount: map['review_amount'],
      latitude: map['latitude'].toDouble(),
      longitude: map['longitude'].toDouble(),
      email: map['email'] ?? '',
      websiteUrl: map['website_url'] ?? '',
      imageUrls: List<String>.from(map['image_urls'] ?? []),
    );
  }
}
