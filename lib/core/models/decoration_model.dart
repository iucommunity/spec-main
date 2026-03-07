class DecorationModel {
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
  double? pricePerEvent;
  double? pricePerPerson;
  String priceType;

  DecorationModel(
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
      this.pricePerEvent,
      this.pricePerPerson,
      this.priceType = 'perEvent',
      this.imageUrls = const []});
  factory DecorationModel.fromMap(Map<String, dynamic> map, String id) {
    return DecorationModel(
      id: id,
      type: map['type'] ?? '',
      title: map['title'],
      pricePerEvent: (map['price_per_event'] ?? map['price'])?.toDouble(),
      pricePerPerson: map['price_per_person']?.toDouble(),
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
      imageUrls: List<String>.from(map['image_urls'] ?? []),
    );
  }
}
