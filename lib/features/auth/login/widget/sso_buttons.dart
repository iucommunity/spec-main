import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:spectraven/common/components/new/sso_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/push_notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

class SSOButtons extends StatelessWidget {
  const SSOButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /*
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF494949)),
            borderRadius: BorderRadius.circular(175758),
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0x8C232323),
              padding: const EdgeInsets.symmetric(vertical: 20),
            ),
            onPressed: () {
              onFacebookSignin(context);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/icons/facebook.png'),
                const SizedBox(width: 12),
                const Text(
                  'Continue with Facebook',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                )
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        */
        SSOButton(
            buttonText: 'Continue with Google',
            onPressed: () {
              onGoogleSignin(context);
            }),
        // Container(
        //   width: double.infinity,
        //   margin: const EdgeInsets.symmetric(horizontal: 8),
        //   decoration: BoxDecoration(
        //     border: Border.all(color: const Color(0xFF494949)),
        //     borderRadius: BorderRadius.circular(175758),
        //   ),
        //   child: ElevatedButton(
        //     style: ElevatedButton.styleFrom(
        //       backgroundColor: const Color(0x8C232323),
        //       padding: const EdgeInsets.symmetric(vertical: 20),
        //     ),
        //     onPressed: () {
        //       onGoogleSignin(context);
        //     },
        //     child: Row(
        //       mainAxisAlignment: MainAxisAlignment.center,
        //       children: [
        //         Image.asset('assets/icons/google.png'),
        //         const SizedBox(width: 12),
        //         const Text(
        //           'Continue with Google',
        //           style: TextStyle(color: Colors.white, fontSize: 16),
        //         )
        //       ],
        //     ),
        //   ),
        // ),
        /*
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF494949)),
            borderRadius: BorderRadius.circular(175758),
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0x8C232323),
              padding: const EdgeInsets.symmetric(vertical: 20),
            ),
            onPressed: () {
              onAppleSignin(context);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/icons/apple.png'),
                const SizedBox(width: 12),
                const Text(
                  'Continue with Apple',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                )
              ],
            ),
          ),
        ),
      */
      ],
    );
  }

  void onGoogleSignin(BuildContext context) async {
    User? user;
    AppHelper.setShowLoading(true);
    try {
      user = await AuthService.signInWithGoogle();
      AppHelper.setShowLoading(false);
      if (user != null) {
        final route = await AuthService.getPostLoginRoute();
        PushNotificationService.instance.saveToken();
        if (context.mounted) context.go(route);
      }
    } on PlatformException catch (e) {
      AppHelper.setShowLoading(false);
      debugPrint('Google sign-in PlatformException: ${e.code} - ${e.message}');
      if (context.mounted) {
        AppHelper.showAlert(
          context: context,
          content: e.message ?? 'Google Sign-In failed. Please try again.',
        );
      }
    } on FirebaseAuthException catch (e) {
      AppHelper.setShowLoading(false);
      if (context.mounted) {
        AppHelper.showAlert(
          context: context,
          content: e.message ?? 'Failed to login with Google',
        );
      }
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      AppHelper.setShowLoading(false);
      if (context.mounted) {
        String errorMessage = 'Failed to login with Google';
        if (e.toString().contains('SHA-1')) {
          errorMessage = 'Configuration error: Please verify SHA-1 fingerprint in Firebase Console';
        } else if (e.toString().isNotEmpty) {
          errorMessage = e.toString();
        }
        AppHelper.showAlert(
          context: context,
          content: errorMessage,
        );
      }
    }
  }

  void onAppleSignin(BuildContext context) async {
    User? user;
    AppHelper.setShowLoading(true);
    try {
      user = await AuthService.signInWithApple();
      AppHelper.setShowLoading(false);
      if (user != null) {
        final route = await AuthService.getPostLoginRoute();
        PushNotificationService.instance.saveToken();
        if (context.mounted) context.go(route);
      }
    } catch (e) {
      AppHelper.setShowLoading(false);
      debugPrint('Apple sign-in error: $e');
      if (context.mounted) {
        AppHelper.showAlert(context: context, content: 'Failed to login');
      }
    }
  }

  void onFacebookSignin(BuildContext context) async {
    User? user;
    AppHelper.setShowLoading(true);
    try {
      user = await AuthService.signInWithFacebook();
      AppHelper.setShowLoading(false);
      if (user != null) {
        final route = await AuthService.getPostLoginRoute();
        PushNotificationService.instance.saveToken();
        if (context.mounted) context.go(route);
      }
    } catch (e) {
      AppHelper.setShowLoading(false);
      if (context.mounted) {
        AppHelper.showAlert(context: context, content: 'Failed to login');
      }
    }
  }
}
