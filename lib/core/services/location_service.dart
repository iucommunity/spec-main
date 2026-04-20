import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LocationService {
  final String apiKey =
      dotenv.env['GOOGLE_API_KEY_${Platform.isAndroid ? 'ANDROID' : 'IOS'}']!;

  Future<Map<String, dynamic>?> getCoordinates(String address) async {
    final url =
        'https://maps.googleapis.com/maps/api/geocode/json?address=${Uri.encodeComponent(address)}&key=$apiKey';
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final results = data['results'] as List;
      if (results.isNotEmpty) {
        final location = results[0]['geometry']['location'];
        final fullAddress = results[0]['formatted_address'];
        final addressComponents = results[0]['address_components'] as List;

        // Extract validated address components from Google's response
        // Note: address1 (apartment/suite) is not validated by Google and should remain user-entered
        String streetAddress = '';
        String city = '';
        String state = '';
        String zipCode = '';

        for (var component in addressComponents) {
          final types = List<String>.from(component['types']);
          final longName = component['long_name'] ?? '';
          final shortName = component['short_name'] ?? '';

          // Collect street number and route in order
          if (types.contains('street_number')) {
            streetAddress += longName;
          } else if (types.contains('route')) {
            if (streetAddress.isNotEmpty) {
              streetAddress += ' $longName';
            } else {
              streetAddress = longName;
            }
          }

          if (types.contains('locality')) {
            city = longName;
          }

          if (types.contains('administrative_area_level_1')) {
            state = shortName.isNotEmpty ? shortName : longName;
          }

          if (types.contains('postal_code')) {
            zipCode = longName;
          }
        }

        return {
          'latitude': location['lat'],
          'longitude': location['lng'],
          'full_address': fullAddress,
          'address': streetAddress.trim(),
          'city': city.trim(),
          'state': state.trim(),
          'zip_code': zipCode.trim(),
        };
      } else {
        return null;
      }
    }
    throw Exception();
  }

  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 3958.8;

    double lat1Rad = _degreesToRadians(lat1);
    double lon1Rad = _degreesToRadians(lon1);
    double lat2Rad = _degreesToRadians(lat2);
    double lon2Rad = _degreesToRadians(lon2);

    double dLat = lat2Rad - lat1Rad;
    double dLon = lon2Rad - lon1Rad;
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1Rad) * cos(lat2Rad) * sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c; // Distance in miles
  }

  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }
}
