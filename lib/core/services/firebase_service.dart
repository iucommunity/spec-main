import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as path;

class FirebaseService {
  static CollectionReference<Map<String, dynamic>> userCollection =
      FirebaseFirestore.instance.collection('users');
  static CollectionReference<Map<String, dynamic>> venueCollection =
      FirebaseFirestore.instance.collection('venues');
  static CollectionReference<Map<String, dynamic>> cateringCollection =
      FirebaseFirestore.instance.collection('caterings');
  static CollectionReference<Map<String, dynamic>> decorationCollection =
      FirebaseFirestore.instance.collection('decorations');
  static CollectionReference<Map<String, dynamic>> talentCollection =
      FirebaseFirestore.instance.collection('talents');

  /// Helper method to get the current user's UID safely
  static String _getUserId() {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User must be authenticated');
    }
    return uid;
  }
  static Future<File> resizeImage(
      File imageFile, int maxWidth, int maxHeight) async {
    final originalBytes = await imageFile.readAsBytes();
    final originalImage = img.decodeImage(originalBytes);

    if (originalImage == null) throw Exception('Could not decode image.');

    final originalWidth = originalImage.width;
    final originalHeight = originalImage.height;

    // No need to resize if already smaller than max dimensions
    if (originalWidth <= maxWidth && originalHeight <= maxHeight) {
      return imageFile;
    }

    // Calculate the scale factor to fit within max dimensions
    final widthRatio = maxWidth / originalWidth;
    final heightRatio = maxHeight / originalHeight;
    final scale = widthRatio < heightRatio ? widthRatio : heightRatio;

    final newWidth = (originalWidth * scale).round();
    final newHeight = (originalHeight * scale).round();

    final resizedImage = img.copyResize(
      originalImage,
      width: newWidth,
      height: newHeight,
    );

    final tempDir = await getTemporaryDirectory();
    final targetPath =
        path.join(tempDir.path, 'resized_${path.basename(imageFile.path)}');
    return File(targetPath)..writeAsBytesSync(img.encodeJpg(resizedImage));
  }

  static Future<String> storeImageAndGetUrl(
      String imagePath, String basePath, String name) async {
    try {
      final file = await resizeImage(File(imagePath), 600, 800);
      String fileName = '$name.jpg';
      final storageRef = FirebaseStorage.instance.ref();
      final imageRef = storageRef.child('$basePath/$fileName');
      final metadata = SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {'owner': _getUserId()});
      await imageRef.putFile(file, metadata);
      String downloadURL = await imageRef.getDownloadURL();
      return downloadURL;
    } catch (e) {
      return '';
    }
  }

  static Future<String> storeVideoAndGetUrl(
      String videoPath, String basePath) async {
    try {
      String fileName = '${Uuid().v4()}.mp4';
      final storageRef = FirebaseStorage.instance.ref();
      final imageRef = storageRef.child('$basePath/$fileName');
      await imageRef.putFile(File(videoPath));
      String downloadURL = await imageRef.getDownloadURL();
      return downloadURL;
    } catch (e) {
      return '';
    }
  }

  static Future<String> storeThumbnailAndGetUrl(
      String videoPath, String basePath) async {
    try {
      final thumbnail = await AppHelper.getThumbnailFromVideo(videoPath);
      if (thumbnail == null) {
        return '';
      }
      String fileName = '${Uuid().v4()}.png';
      final storageRef = FirebaseStorage.instance.ref();
      final imageRef = storageRef.child('$basePath/$fileName');
      await imageRef.putData(
          thumbnail, SettableMetadata(contentType: 'image/jpeg'));
      String downloadURL = await imageRef.getDownloadURL();
      return downloadURL;
    } catch (e) {
      return '';
    }
  }

  static Future<List<String>> storeImagesAndGetUrl(
      List<String> imagePaths, String basePath) async {
    try {
      List<Future<String>> uploadFutures = imagePaths
          .asMap()
          .entries
          .map((entry) =>
              storeImageAndGetUrl(entry.value, basePath, entry.key.toString()))
          .toList();

      List<String> urls = await Future.wait(uploadFutures);
      if (urls.any((url) => url.isEmpty)) {
        return [];
      }

      return urls;
    } catch (e) {
      return [];
    }
  }

  static Future<String> getStripeLoginLink() async {
    try {
      debugPrint('📞 Calling cloud function: getLoginLink');
      HttpsCallableResult result = await FirebaseFunctions.instance
          .httpsCallable('getLoginLink')
          .call({'user_id': _getUserId()});
      debugPrint('✅ getLoginLink success');
      return result.data;
    } catch (e) {
      debugPrint('❌ getLoginLink error: $e');
      return '';
    }
  }

  static Future<String> getOnboardingLink() async {
    try {
      HttpsCallableResult result = await FirebaseFunctions.instance
          .httpsCallable('getOnboardingLink')
          .call({'user_id': _getUserId()});
      return result.data;
    } catch (e) {
      return '';
    }
  }

  static Future<bool> checkAccountCreated() async {
    try {
      final data =
          await FirebaseService.userCollection.doc(_getUserId()).get();
      return data.data()!['onboarding_finished'] ?? false;
    } catch (error) {
      return false;
    }
  }

  static Future<dynamic> chargeTip(double amount) async {
    try {
      HttpsCallableResult result = await FirebaseFunctions.instance
          .httpsCallable('chargeTip')
          .call({'amount': amount});
      return {'success': true};
    } catch (error) {
      return {'success': false, 'message': 'Failed to tip'};
    }
  }

  static Future<bool> postVideo(String path, String description) async {
    try {
      final videoUrl = await storeVideoAndGetUrl(path, 'videos');
      if (videoUrl == '') {
        return false;
      }
      final thumbnailUrl = await storeThumbnailAndGetUrl(path, 'videos');
      if (thumbnailUrl == '') {
        return false;
      }
      await FirebaseFirestore.instance.collection('posts').add({
        'user_id': _getUserId(),
        'description': description,
        'created_at': FieldValue.serverTimestamp(),
        'video_url': videoUrl,
        'thumbnail_url': thumbnailUrl
      });
      return true;
    } catch (e) {
      return false;
    }
  }
}
