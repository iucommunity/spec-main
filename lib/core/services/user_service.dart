import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/location_service.dart';
import 'package:firebase_storage/firebase_storage.dart';

class UserService {
  static Future<bool> checkProfileCompleted() async {
    final uid = AuthService.me?.uid;
    if (uid == null) return false;
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    if (!userDoc.exists) return false;
    return userDoc.data()!['profile_completed'] != null;
  }

  static Future<void> createProfile(
    String firstName,
    String lastName,
    String phoneNumber,
    String address,
    String address1,
    String city,
    String state,
    String country,
    String zipCode,
    String fullAddress,
    double latitude,
    double longitude,
  ) async {
    await FirebaseFunctions.instance.httpsCallable('createProfile').call({
      'first_name': firstName,
      'last_name': lastName,
      'phone_number': phoneNumber,
      'address': address,
      'address1': address1,
      'city': city,
      'country': country,
      'state': state,
      'zip_code': zipCode,
      'full_address': fullAddress,
      'latitude': latitude,
      'longitude': longitude,
    });
  }

  static Future<void> updateUserProfile({
    required String firstName,
    required String lastName,
    required String address,
    required String address1,
    String? city,
    required String state,
    required String zipCode,
    File? newImage,
    String? currentAvatarUrl,
  }) async {
    final LocationService _locationService = LocationService();
    final coordinates = await _locationService
        .getCoordinates('$address $address1, $city, $state, $zipCode');
    if (coordinates == null) {
      throw Exception();
    }
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User must be authenticated to update profile');
    }
    String avatarUrl = currentAvatarUrl ?? '';
    Reference ref = FirebaseStorage.instance
        .ref()
        .child('user_avatars')
        .child('$uid.png');
    if (newImage != null) {
      await ref.putFile(newImage);
      avatarUrl = await ref.getDownloadURL();
    }
    try {
      // Use validated address components from Google's Geocoding API
      final validatedAddress = (coordinates['address'] as String? ?? '').trim();
      final validatedCity = (coordinates['city'] as String? ?? '').trim();
      final validatedState = (coordinates['state'] as String? ?? '').trim();
      final validatedZipCode = (coordinates['zip_code'] as String? ?? '').trim();

      // Use validated values if available, otherwise use original values
      final finalAddress = validatedAddress.isNotEmpty ? validatedAddress : address;
      final finalCity = validatedCity.isNotEmpty ? validatedCity : (city ?? '');
      final finalState = validatedState.isNotEmpty ? validatedState : state;
      final finalZipCode = validatedZipCode.isNotEmpty ? validatedZipCode : zipCode;

      await FirebaseFunctions.instance.httpsCallable('updateProfile').call({
        'first_name': firstName,
        'last_name': lastName,
        'address': finalAddress,
        'address1': address1,
        'city': finalCity,
        'state': finalState,
        'zip_code': finalZipCode,
        'full_address': coordinates['full_address'] as String,
        'latitude': coordinates['latitude'] as double,
        'longitude': coordinates['longitude'] as double,
        'avatar_url': avatarUrl,
      });
      AuthService.meDetail?.firstName = firstName;
      AuthService.meDetail?.lastName = lastName;
      AuthService.meDetail?.address = finalAddress;
      AuthService.meDetail?.address1 = address1;
      AuthService.meDetail?.city = finalCity;
      AuthService.meDetail?.state = finalState;
      AuthService.meDetail?.zipCode = finalZipCode;
      AuthService.meDetail?.avatarUrl = avatarUrl;

      AuthService.meDetail?.latitude = coordinates['latitude'] as double;
      AuthService.meDetail?.longitude = coordinates['longitude'] as double;
      AuthService.meDetail?.fullAddress = coordinates['full_address'] as String;
    } catch (e) {
      if (newImage != null) {
        await ref.delete();
      }
      rethrow;
    }
  }

  static addContact(String phone, String username) async {
    await FirebaseFunctions.instance.httpsCallable('addContact').call({
      'phone': phone,
      'username': username,
    });
  }

  static sendContactRequest(String contactId) async {
    await FirebaseFunctions.instance.httpsCallable('sendContactRequest').call({
      'contact_id': contactId,
    });
  }

  static processContactRequest(String id, bool accept) async {
    await FirebaseFunctions.instance
        .httpsCallable('processContactRequest')
        .call({'id': id, 'accept': accept});
  }
}
