class UserModel {
  String id;
  String firstName;
  String lastName;
  String email;
  String phoneNumber;
  bool onboardingFinished;
  bool profileCompleted;
  String state;
  String? city;
  String country;
  String address;
  String address1;
  double latitude;
  double longitude;
  String fullAddress;
  String zipCode;
  String stripeAccountId;
  String walletAddress;
  String virtualWalletAddress;
  String avatarUrl;
  bool isVendor;
  double averageRating;
  int reviewAmount;
  UserModel(
      {required this.id,
      required this.firstName,
      required this.lastName,
      required this.email,
      required this.phoneNumber,
      required this.onboardingFinished,
      required this.profileCompleted,
      required this.state,
      this.city,
      required this.address,
      required this.address1,
      required this.zipCode,
      required this.latitude,
      required this.country,
      required this.longitude,
      required this.fullAddress,
      required this.stripeAccountId,
      required this.walletAddress,
      required this.virtualWalletAddress,
      required this.avatarUrl,
      required this.isVendor,
      required this.averageRating,
      required this.reviewAmount});

  // Factory constructor to create UserModel from JSON
  factory UserModel.fromJson(Map<String, dynamic> json, String id) {
    return UserModel(
        id: id,
        firstName: json['first_name'] ?? '',
        lastName: json['last_name'] ?? '',
        email: json['email'],
        phoneNumber: json['phone_number'] ?? '',
        onboardingFinished: json['onboarding_finished'] ?? false,
        profileCompleted: json['profile_completed'] ?? false,
        state: json['state'] ?? '',
        city: json['city'] ?? '',
        country: json['country'] ?? 'US',
        address: json['address'] ?? '',
        address1: json['address1'] ?? '',
        zipCode: json['zip_code'] ?? '',
        latitude: json['latitude'] ?? 0,
        longitude: json['longitude'] ?? 0,
        fullAddress: json['full_address'] ?? '',
        stripeAccountId: json['stripe_account_id'] ?? '',
        walletAddress: json['wallet_address'] ?? '',
        virtualWalletAddress: json['virtual_wallet_address'] ?? '',
        avatarUrl: json['avatar_url'] ?? '',
        isVendor: json['is_vendor'] ?? false,
        averageRating: (json['average_rating'] ?? 0).toDouble(),
        reviewAmount: json['review_amount'] ?? 0);
  }
}
