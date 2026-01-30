class TalentModel {
  String id;
  String type; // DJ, Live Band, Comedian, Magician, Dancer, MC/Host
  String name;
  List<String> profileImageUrl;
  String description;
  List<String>?
      specialties; // e.g., genres for DJs, types of magic for Magicians
  List<String>? eventTypes;
  double? hourlyRate;
  double? eventlyRate;
  double averageRating;
  int reviewAmount;
  String phoneNumber;
  String email;
  String address;
  String? address1;
  String city;
  String state;
  String zipCode;
  List<String>? equipments;
  bool hasLightingSetup;
  int yearsOfExperience;
  List<String> socialMediaLinks;
  List<String> availableDates;

  // Additional fields for specific talent types
  int? groupSize; // For Live Bands
  String? comedyStyle; // For Comedians
  String? danceStyle; // For Dancers
  String? hostingStyle; // For MCs/Hosts

  TalentModel({
    this.id = "",
    required this.type,
    required this.name,
    required this.profileImageUrl,
    required this.description,
    required this.specialties,
    required this.eventTypes,
    required this.hourlyRate,
    required this.eventlyRate,
    required this.averageRating,
    required this.reviewAmount,
    required this.phoneNumber,
    required this.email,
    required this.address,
    required this.address1,
    required this.city,
    required this.state,
    required this.zipCode,
    this.equipments = const [],
    this.hasLightingSetup = false,
    required this.yearsOfExperience,
    this.socialMediaLinks = const [],
    this.availableDates = const [],
    this.groupSize,
    this.comedyStyle,
    this.danceStyle,
    this.hostingStyle,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'name': name,
      'profile_image_url': profileImageUrl,
      'description': description,
      'specialties': specialties,
      'event_types': eventTypes,
      'hourly_rate': hourlyRate,
      'evently_rate': eventlyRate,
      'average_rating': averageRating,
      'review_amount': reviewAmount,
      'phone_number': phoneNumber,
      'email': email,
      'address': address,
      'address1': address1,
      'city': city,
      'state': state,
      'zip_code': zipCode,
      'equipment': equipments,
      'has_lighting_setup': hasLightingSetup,
      'years_of_experience': yearsOfExperience,
      'social_media_links': socialMediaLinks,
      'available_dates': availableDates,
      'group_size': groupSize,
      'comedy_style': comedyStyle,
      'dance_style': danceStyle,
      'hosting_style': hostingStyle,
    };
  }

  factory TalentModel.fromMap(Map<String, dynamic> map, String id) {
    return TalentModel(
      id: id,
      type: map['type'],
      name: map['name'],
      profileImageUrl: List<String>.from(map['profile_image_url'] ?? []),
      description: map['description'],
      specialties: List<String>.from(map['specialties'] ?? []),
      eventTypes: List<String>.from(map['event_types'] ?? []),
      hourlyRate: (map['hourly_rate'] ?? 0).toDouble(),
      eventlyRate: (map['evently_rate'] ?? 0).toDouble(),
      averageRating: map['average_rating'].toDouble(),
      reviewAmount: map['review_amount'],
      phoneNumber: map['phone_number'],
      email: map['email'],
      address: map['address'],
      address1: map['address1'],
      city: map['city'],
      state: map['state'],
      zipCode: map['zip_code'],
      equipments: List<String>.from(map['equipment'] ?? []),
      hasLightingSetup: map['has_lighting_setup'] ?? false,
      yearsOfExperience: map['years_of_experience'],
      socialMediaLinks: List<String>.from(map['social_media_links'] ?? []),
      availableDates: List<String>.from(map['available_dates'] ?? []),
      groupSize: map['group_size'],
      comedyStyle: map['comedy_style'],
      danceStyle: map['dance_style'],
      hostingStyle: map['hosting_style'],
    );
  }
}
