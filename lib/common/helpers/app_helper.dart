import 'dart:io';
import 'dart:ui';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:spectraven/core/constants/app_constants.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AppHelper {
  static ValueNotifier<bool> showLoading = ValueNotifier(false);
  static ValueNotifier<int> unreadCount = ValueNotifier(0);
  static ValueNotifier<int> notificationCount = ValueNotifier(0);
  static bool isValidEmail({required String email}) {
    return AppConstants.emailRegex.hasMatch(email);
  }

  static bool checkPassword({required String password}) {
    return AppConstants.passwordRegex.hasMatch(password);
  }

  static void popAllAndPush(BuildContext context, {String? route}) {
    if (context.canPop()) {
      context.pop();
      Future.microtask(() => popAllAndPush(context, route: route));
    } else {
      if (route != null) context.push(route);
    }
  }

  static Future<dynamic> showAlert({
    required BuildContext context,
    String? title,
    String? content,
    bool showOkButton = true,
    bool showCancelButton = false,
    String okText = 'OK',
    String cancelText = 'Cancel',
    VoidCallback? onOkPressed,
    VoidCallback? onCancelPressed,
    bool barrierDismissible = true,
  }) {
    return showCupertinoDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext context) {
        return CupertinoAlertDialog(
          title: title != null ? Text(title) : null,
          content: content != null
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(content),
                )
              : null,
          actions: [
            if (showCancelButton)
              CupertinoDialogAction(
                onPressed: () {
                  onCancelPressed?.call();
                  Navigator.of(context).pop('Cancel');
                },
                child: Text(cancelText),
              ),
            if (showOkButton)
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () {
                  onOkPressed?.call();
                  Navigator.of(context).pop('OK');
                },
                child: Text(okText),
              ),
          ],
        );
      },
    );
  }

  static void showPopup(BuildContext context, Widget child,
      {Function(dynamic)? onPop}) {
    final callback = onPop ?? (dynamic _) {};
    showCupertinoModalPopup(
        context: context,
        // barrierDismissible: true,
        builder: (context) {
          return GestureDetector(
              onTap: FocusManager.instance.primaryFocus?.unfocus,
              behavior: HitTestBehavior.translucent,
              child: CupertinoPageScaffold(
                  backgroundColor: Colors.transparent,
                  child: SingleChildScrollView(
                      child: Container(
                          margin: const EdgeInsets.fromLTRB(10, 0, 10, 48),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 24),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F1328),
                            border: Border.all(
                                color: const Color(0x1FFFFFFF), width: 1),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: DefaultTextStyle.merge(
                            style: const TextStyle(
                              decoration: TextDecoration.none,
                            ),
                            child: child,
                          )))));
        }).then(callback);
  }

  static void setShowLoading(bool isLoading) {
    showLoading.value = isLoading;
  }

  static String formatDateTime(DateTime dateTime) {
    // Create a formatter
    final formatter = DateFormat('dd MMM yyyy hh:mm a');

    // Append the time zone abbreviation
    return formatter.format(dateTime);
  }

  static String combineStringsAlphabetically(String str1, String str2) {
    if (str1.compareTo(str2) <= 0) {
      return '${str1}_$str2';
    } else {
      return '${str2}_$str1';
    }
  }

  static String formatNotificationTime(DateTime start, DateTime end) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    String dateStr;
    if (start.year == now.year && end.year == now.year) {
      if (start.day == today.day) {
        dateStr = "Today";
      } else if (start.day == tomorrow.day) {
        dateStr = "Tomorrow";
      } else if (start.day == yesterday.day) {
        dateStr = "Yesterday";
      } else {
        dateStr = DateFormat('MMM d').format(start);
      }
    } else {
      dateStr = DateFormat('MMM d, y').format(start);
    }

    String timeStr;
    if (start.day == end.day &&
        start.month == end.month &&
        start.year == end.year) {
      // Same day event
      timeStr =
          "${DateFormat('h:mm a').format(start)} - ${DateFormat('h:mm a').format(end)}";
    } else {
      // Multi-day event (rare case for your scenario, but included for completeness)
      timeStr =
          "${DateFormat('h:mm a').format(start)} - ${DateFormat('MMM d, y').format(end)} ${DateFormat('h:mm a').format(end)}";
    }

    return "$dateStr, $timeStr";
  }

  static String formatDouble(dynamic a) {
    return a.toStringAsFixed(2);
  }

  static showAccountOnboardingPage(BuildContext context) async {
    setShowLoading(true);
    String url = await FirebaseService.getOnboardingLink();
    setShowLoading(false);
    if (!context.mounted) return;
    if (url == '') {
      AppHelper.showAlert(
          context: context, content: 'Failed to get onboarding link');
      return;
    }
    late BuildContext dialogContext;
    final controller = WebViewController()
      ..loadRequest(Uri.parse(url))
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
          NavigationDelegate(onNavigationRequest: (request) {
        debugPrint('Navigation: ${request.url}');
        if (request.url == "https://spectraven.com/refresh" ||
            request.url == "https://spectraven.com/return") {
          Navigator.of(dialogContext)
              .pop(request.url == "https://spectraven.com/return");
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
      }));
    final result = await showDialog(
        context: context,
        builder: (dcontext) {
          dialogContext = dcontext;
          return Scaffold(
            body: WebViewWidget(controller: controller),
          );
        });
    // Refresh cached user data so other pages see the updated
    // stripe_account_id and onboardingFinished values.
    if (result == true) {
      try {
        final snapshot = await FirebaseService.userCollection
            .doc(AuthService.me!.uid)
            .get();
        if (snapshot.exists && snapshot.data() != null) {
          AuthService.meDetail =
              UserModel.fromJson(snapshot.data()!, snapshot.id);
        }
      } catch (e) {
        debugPrint('Failed to refresh user data: $e');
      }
    }
    return result;
  }

  static void showAccountPage(BuildContext context) async {
    setShowLoading(true);
    String url = await FirebaseService.getStripeLoginLink();
    setShowLoading(false);
    if (!context.mounted) return;
    if (url == '') {
      AppHelper.showAlert(
          context: context, content: 'Failed to get login link');
      return;
    }
    late BuildContext dialogContext;
    final controller = WebViewController()
      ..loadRequest(Uri.parse(url))
      ..setJavaScriptMode(JavaScriptMode.unrestricted);
    showDialog(
      context: context,
      builder: (dcontext) {
        dialogContext = dcontext;
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              color: Colors.white,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            // actions: [
            //   IconButton(
            //     color: Colors.white,
            //     icon: const Icon(Icons.refresh),
            //     onPressed: () => controller.reload(),
            //   ),
            // ],
            backgroundColor: Color(0xff161616),
            title: Text('Your account', style: TextStyle(color: Colors.white)),
          ),
          body: WebViewWidget(controller: controller),
        );
      },
    );
  }

  static Future<bool> deleteFile(String path) async {
    try {
      File fileToDelete = File(path);
      await fileToDelete.delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<Uint8List?> getThumbnailFromVideo(String videoPath) async {
    try {
      Uint8List? bytes;
      bytes = await VideoThumbnail.thumbnailData(
          video: videoPath, imageFormat: ImageFormat.JPEG, timeMs: 0);
      return bytes;
    } catch (e) {
      return null;
    }
  }

  static String priceToString(double price, isUSD) {
    final s = price % 1 == 0
        ? price.toInt().toString()
        : price.toStringAsFixed(2);
    // USDC branch dropped — Stripe (USD) is the only paid mode now. The
    // `isUSD` parameter is kept so call sites compile, but its value no
    // longer matters.
    return "\$$s";
  }

  static String priceToStringByType(double price, String payType) {
    // USDC / Both collapsed to USD now that the blockchain layer is gone.
    // Legacy events with payType == 'USDC' or 'Both' are treated as USD.
    if (payType == 'Free') return 'Free';
    return priceToString(price, true);
  }

  splitSignature(String signedData) {
    String signature =
        signedData.startsWith('0x') ? signedData.substring(2) : signedData;

    if (signature.length != 130) {
      throw Exception('Invalid signature');
    }
    String r = '0x' + signature.substring(0, 64);
    String s = '0x' + signature.substring(64, 128);
    int v = int.parse(signature.substring(128, 130), radix: 16);
    return {'r': r, 's': s, 'v': v};
  }
}
