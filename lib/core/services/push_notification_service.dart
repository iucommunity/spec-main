import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:spectraven/core/services/auth_service.dart';

/// Top-level background handler — must be a top-level function (not a method).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is auto-initialized by FlutterFire; nothing else needed here.
  // The system tray notification is shown automatically by FCM.
}

class PushNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Android notification channel for high-importance notifications.
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'spectraven_default',
    'SpectraVen Notifications',
    description: 'Default notification channel for SpectraVen',
    importance: Importance.high,
  );

  /// Call once at app startup (after Firebase.initializeApp).
  static Future<void> init() async {
    // Register the background handler.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Request permission (iOS + Android 13+).
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Create the Android notification channel.
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // Initialize flutter_local_notifications for foreground display.
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Show notifications in foreground on iOS.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Listen for foreground messages and show local notification.
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // Handle notification tap when app is in background (not terminated).
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Handle notification tap when app was terminated.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }
  }

  /// Save the FCM token to Firestore under the user's document.
  /// Call this after sign-in / on app resume.
  static Future<void> saveToken() async {
    final user = AuthService.me;
    if (user == null) return;

    try {
      final token = await _messaging.getToken();
      if (token == null) return;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {'fcm_tokens': FieldValue.arrayUnion([token])},
        SetOptions(merge: true),
      );

      // Listen for token refresh.
      _messaging.onTokenRefresh.listen((newToken) async {
        final uid = AuthService.me?.uid;
        if (uid == null) return;
        // Remove old, add new.
        final batch = FirebaseFirestore.instance.batch();
        final ref = FirebaseFirestore.instance.collection('users').doc(uid);
        batch.update(ref, {'fcm_tokens': FieldValue.arrayRemove([token])});
        batch.update(ref, {'fcm_tokens': FieldValue.arrayUnion([newToken])});
        await batch.commit();
      });
    } catch (e) {
      debugPrint('PushNotificationService.saveToken error: $e');
    }
  }

  /// Remove the current FCM token on sign-out.
  static Future<void> removeToken() async {
    final user = AuthService.me;
    if (user == null) return;

    try {
      final token = await _messaging.getToken();
      if (token == null) return;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'fcm_tokens': FieldValue.arrayRemove([token])},
      );
    } catch (e) {
      debugPrint('PushNotificationService.removeToken error: $e');
    }
  }

  // ─── Private helpers ───

  static void _showForegroundNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    _localNotifications.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: message.data['route'],
    );
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    // Navigation is handled via the route payload.
    // The GoRouter navigatorKey approach is set up in main.dart.
    final route = message.data['route'];
    if (route != null && _onNavigate != null) {
      _onNavigate!(route);
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    final route = response.payload;
    if (route != null && _onNavigate != null) {
      _onNavigate!(route);
    }
  }

  /// Set by the app to handle deep-link navigation from notification taps.
  static void Function(String route)? _onNavigate;
  static set onNavigate(void Function(String route) handler) {
    _onNavigate = handler;
  }
}
