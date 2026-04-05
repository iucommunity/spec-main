import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, debugPrint;
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/core/models/user_model.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: defaultTargetPlatform == TargetPlatform.iOS
        ? '1039792030799-atv1q12o3cq100asbjnlaplukqlg1jkg.apps.googleusercontent.com'
        : defaultTargetPlatform == TargetPlatform.android
            ? '1039792030799-tu5ng7h75qeectg47tqme6mmjtofpvpc.apps.googleusercontent.com'
            : null,
    serverClientId: '1039792030799-d02qhcmt17d50ndi49kd8upg92i2vmpn.apps.googleusercontent.com',
  );
  static UserModel? meDetail;
  static User? get me => _auth.currentUser;
  static Future<User> signInWithEmailPassword(
      String email, String password) async {
    UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email, password: password);
    return result.user!;
  }

  static Future<void> signOut() async {
    _googleSignIn.signOut();
    await _auth.signOut();
  }

  static Future<User> signUp(String email, String password) async {
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    return credential.user!;
  }

  static Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;
      
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw Exception(
          'Google Sign-In returned no ID token. '
          'Verify that the serverClientId (Web client) is correctly configured '
          'in Google Cloud Console and that Google Sign-In is enabled in Firebase Authentication.',
        );
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential result = await _auth.signInWithCredential(credential);
      return result.user!;
    } on PlatformException catch (e) {
      // Handle platform-specific errors (e.g., Android error code 10)
      if (e.code == 'sign_in_failed') {
        throw Exception(
          'Google Sign-In failed. Please ensure:\n'
          '1. SHA-1 fingerprint is correctly configured in Firebase Console\n'
          '2. Google Sign-In is enabled in Firebase Authentication\n'
          '3. OAuth client IDs are correctly configured\n'
          'Error details: ${e.message ?? e.toString()}',
        );
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  // Sign in with Facebook
  static Future<User?> signInWithFacebook() async {
    final LoginResult result = await FacebookAuth.instance.login();
    if (result.status == LoginStatus.success) {
      final OAuthCredential credential =
          FacebookAuthProvider.credential(result.accessToken!.tokenString);
      UserCredential authResult = await _auth.signInWithCredential(credential);
      return authResult.user!;
    } else if (result.status == LoginStatus.cancelled) {
      return null;
    }
    throw Exception();
  }

  // Sign in with Apple
  static Future<User?> signInWithApple() async {
    // final rawNonce = generateNonce();
    // final nonce = sha256ofString(rawNonce);
    // AuthorizationCredentialAppleID appleCredential;
    // try {
    //   appleCredential = await SignInWithApple.getAppleIDCredential(
    //     scopes: [
    //       AppleIDAuthorizationScopes.email,
    //       AppleIDAuthorizationScopes.fullName,
    //     ],
    //     nonce: nonce,
    //   );
    // } on SignInWithAppleAuthorizationException catch (e) {
    //   if (e.code == AuthorizationErrorCode.canceled) {
    //     return null;
    //   }
    //   rethrow;
    // } catch (e) {
    //   rethrow;
    // }

    // final oauthCredential = OAuthCredential(
    //   providerId: 'apple.com',
    //   signInMethod: 'oauth',
    //   accessToken: appleCredential.identityToken,
    //   idToken: appleCredential.identityToken,
    // );

    // UserCredential result = await _auth.signInWithCredential(oauthCredential);
    final result =
        await FirebaseAuth.instance.signInWithProvider(AppleAuthProvider());
    return result.user!;
  }

  static String generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)])
        .join();
  }

  static String sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static Future<void> sendVerificationEmail(String email) async {
    debugPrint('📞 Calling sendVerificationEmail for: $email');

    final callable = FirebaseFunctions.instance.httpsCallable('sendVerificationEmail');

    if (Platform.isIOS) {
      // iOS workaround: Add small delay to let Swift Concurrency context initialize
      await Future.delayed(const Duration(milliseconds: 50));
      try {
        await callable.call({'email': email}).timeout(
          const Duration(seconds: 30),
        );
        debugPrint('✅ sendVerificationEmail success');
      } catch (e) {
        debugPrint('⚠️ sendVerificationEmail first attempt failed, retrying: $e');
        // Retry once if fails on iOS
        await Future.delayed(const Duration(milliseconds: 100));
        try {
          await callable.call({'email': email});
          debugPrint('✅ sendVerificationEmail success on retry');
        } catch (retryError) {
          debugPrint('❌ sendVerificationEmail failed on retry: $retryError');
          rethrow;
        }
      }
    } else {
      // Android - works normally
      try {
        await callable.call({'email': email});
        debugPrint('✅ sendVerificationEmail success');
      } catch (e) {
        debugPrint('❌ sendVerificationEmail error: $e');
        rethrow;
      }
    }
  }

  static Future<bool> verifyCode(String code, String email) async {
    debugPrint('📞 Calling verifyCode for: $email');

    final callable = FirebaseFunctions.instance.httpsCallable('verifyCode');

    if (Platform.isIOS) {
      // iOS workaround: Add small delay to let Swift Concurrency context initialize
      await Future.delayed(const Duration(milliseconds: 50));
      try {
        final result = await callable.call({'vcode': code, 'email': email}).timeout(
          const Duration(seconds: 30),
        );
        debugPrint('✅ verifyCode success');
        return result.data;
      } catch (e) {
        debugPrint('⚠️ verifyCode first attempt failed, retrying: $e');
        // Retry once if fails on iOS
        await Future.delayed(const Duration(milliseconds: 100));
        try {
          final result = await callable.call({'vcode': code, 'email': email});
          debugPrint('✅ verifyCode success on retry');
          return result.data;
        } catch (retryError) {
          debugPrint('❌ verifyCode failed on retry: $retryError');
          rethrow;
        }
      }
    } else {
      // Android - works normally
      try {
        final result = await callable.call({'vcode': code, 'email': email});
        debugPrint('✅ verifyCode success');
        return result.data;
      } catch (e) {
        debugPrint('❌ verifyCode error: $e');
        rethrow;
      }
    }
  }

  /// Checks if the current user has completed their profile.
  /// Returns the route to navigate to: '/profile_complete' or '/my_events'.
  static Future<String> getPostLoginRoute() async {
    final uid = me?.uid;
    if (uid == null) return '/login';
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!doc.exists) return '/profile_complete';
      final data = doc.data()!;
      // Check profile_completed flag, or fall back to checking if first_name exists
      // (for users who completed profile before the flag was added)
      final isComplete = data['profile_completed'] == true ||
          (data['first_name'] != null && (data['first_name'] as String).isNotEmpty);
      if (!isComplete) return '/profile_complete';
      meDetail = UserModel.fromJson(data, doc.id);
      return '/my_events';
    } catch (_) {
      // Firestore read may fail if email not yet verified or rules block access
      return '/my_events';
    }
  }

  static Future<void> updatePassword(
      String password, String email, String vcode) async {
    await FirebaseFunctions.instance
        .httpsCallable('updatePassword')
        .call(<String, dynamic>{
      'email': email,
      'password': password,
      'vcode': vcode
    });
  }
}
