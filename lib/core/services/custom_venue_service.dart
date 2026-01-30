import 'package:cloud_functions/cloud_functions.dart';

class CustomVenueService {
  static Future<dynamic> addCustomVenue(
    String name,
    String address,
    String address1,
    String city,
    String state,
    String zipcode,
    double latitude,
    double longitude,
    String fullyAddress,
  ) async {
    final result =
        await FirebaseFunctions.instance.httpsCallable('addCustomVenue').call({
      'title': name,
      'address': address,
      'address1': address1,
      'city': city,
      'state': state,
      'zip_code': zipcode,
      'latitude': latitude,
      'longitude': longitude,
      'full_address': fullyAddress
    });
    return result.data;
  }
}
