import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  late FlutterLocalNotificationsPlugin _localNotifications;
  static GlobalKey<NavigatorState>? navigatorKey;

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  Future<void> initialize({GlobalKey<NavigatorState>? navKey}) async {
    navigatorKey = navKey;
    debugPrint('🔔 Initializing Notification Service...');

    // Request permissions (iOS only, Android auto-grants)
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('✅ Notification permission granted');
    } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
      debugPrint('⚠️ Provisional notification permission granted');
    } else {
      debugPrint('❌ Notification permission denied');
    }

    // Initialize local notifications for foreground messages
    _initializeLocalNotifications();

    // Get and store FCM token for this device
    await _saveFCMToken();

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📬 Foreground message received: ${message.notification?.title}');
      _handleForegroundMessage(message);
    });

    // Handle background message tap (when app is in background/terminated)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('📬 Message opened from background: ${message.notification?.title}');
      _handleMessageTap(message);
    });

    // Handle token refresh
    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint('🔑 FCM token refreshed: $newToken');
      _updateFCMToken(newToken);
    });

    // Check for notification when app was terminated
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('📬 Initial message (app terminated): ${initialMessage.notification?.title}');
      Future.delayed(const Duration(milliseconds: 500), () {
        _handleMessageTap(initialMessage);
      });
    }

    debugPrint('✅ Notification Service initialized');
  }

  void _initializeLocalNotifications() {
    _localNotifications = FlutterLocalNotificationsPlugin();

    // Android notification channel setup (required for Android 8+)
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    _localNotifications.initialize(
      InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle local notification tap (foreground)
        // Payload can be used to pass data
      },
    );

    // Create Android notification channel (Android 8+)
    _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'spectraven_channel',
            'SpectraVen Notifications',
            description: 'High priority notifications for SpectraVen events',
            importance: Importance.max,
            enableVibration: true,
            enableLights: true,
            playSound: true,
          ),
        );

    debugPrint('✅ Local notifications initialized with channel');
  }

  Future<void> _saveFCMToken() async {
    try {
      if (AuthService.me == null) {
        debugPrint('⚠️ User not authenticated, skipping FCM token save');
        return;
      }

      final token = await _messaging.getToken();
      if (token != null) {
        debugPrint('🔑 FCM Token obtained: ${token.substring(0, 20)}...');
        await _updateFCMToken(token);
      } else {
        debugPrint('⚠️ Failed to get FCM token');
      }
    } catch (e) {
      debugPrint('❌ Error saving FCM token: $e');
    }
  }

  Future<void> _updateFCMToken(String token) async {
    try {
      if (AuthService.me == null) return;

      final userId = AuthService.me!.uid;
      final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

      // Add token to fcm_tokens array
      await userRef.update({
        'fcm_tokens': FieldValue.arrayUnion([token]),
        'updated_at': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ FCM token saved to Firestore for user $userId');
    } catch (e) {
      // Silently fail if user doesn't have permission to update (security rules)
      // FCM token is optional for app functionality
      if (e.toString().contains('PERMISSION_DENIED')) {
        debugPrint('⚠️ FCM token update skipped (permission denied - this is normal)');
      } else {
        debugPrint('❌ Error updating FCM token in Firestore: $e');
      }
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    final data = message.data;

    if (notification != null) {
      // Show local notification in foreground
      _showLocalNotification(
        notification.title ?? 'SpectraVen',
        notification.body ?? '',
        data,
      );

      // Also navigate if needed
      Future.delayed(const Duration(milliseconds: 500), () {
        _handleMessageTap(message);
      });
    }
  }

  void _handleMessageTap(RemoteMessage message) {
    final data = message.data;
    final eventId = data['event_id'];
    final type = data['type'];

    debugPrint('📍 Handling message tap - Type: $type, EventId: $eventId');

    if (eventId == null) return;

    switch (type) {
      case 'new_public_event':
        // Offline or generic public event notification
        navigatorKey?.currentContext?.push('/explore_events/$eventId');
        break;
      case 'online_event_live_started':
        // Attendee notified that organizer started live stream
        navigatorKey?.currentContext?.push('/online_event_live/$eventId');
        break;
      case 'event_starting_soon':
        // Attendee notified that event is about to go live
        navigatorKey?.currentContext?.push('/online_event_live/$eventId');
        break;
      case 'attendee_joined':
        // Organizer notified that attendee joined the online event
        navigatorKey?.currentContext?.push('/explore_events/$eventId');
        break;
      case 'go_live_reminder':
        // Organizer reminded to start live stream
        navigatorKey?.currentContext?.push('/explore_events/$eventId');
        break;
    }
  }

  Future<void> _showLocalNotification(
    String title,
    String body,
    Map<String, dynamic> data,
  ) async {
    const androidDetails = AndroidNotificationDetails(
      'spectraven_channel',
      'SpectraVen Notifications',
      channelDescription: 'Notifications for SpectraVen events',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _localNotifications.show(
      data.hashCode, // Unique ID
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: data.toString(),
    );
  }

  // Call this when user logs out to remove FCM token
  Future<void> removeFCMToken() async {
    try {
      if (AuthService.me == null) return;

      final token = await _messaging.getToken();
      if (token != null) {
        final userId = AuthService.me!.uid;
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({
          'fcm_tokens': FieldValue.arrayRemove([token]),
          'updated_at': FieldValue.serverTimestamp(),
        });
        debugPrint('✅ FCM token removed on logout');
      }
    } catch (e) {
      // Silently fail if user doesn't have permission to update (security rules)
      // This is not critical for logout functionality
      if (e.toString().contains('PERMISSION_DENIED')) {
        debugPrint('⚠️ FCM token removal skipped (permission denied - this is normal)');
      } else {
        debugPrint('❌ Error removing FCM token: $e');
      }
    }
  }

  // Diagnostic method to check FCM setup
  Future<Map<String, dynamic>> diagnoseNotifications() async {
    final diagnostics = <String, dynamic>{};

    // Check user auth
    diagnostics['user_authenticated'] = AuthService.me != null;
    if (AuthService.me != null) {
      diagnostics['user_id'] = AuthService.me!.uid;
    }

    // Check FCM token
    try {
      final token = await _messaging.getToken();
      diagnostics['fcm_token_obtained'] = token != null;
      if (token != null) {
        diagnostics['fcm_token_preview'] = '${token.substring(0, 20)}...';
      }
    } catch (e) {
      diagnostics['fcm_token_error'] = e.toString();
    }

    // Check notification settings
    try {
      final settings = await _messaging.getNotificationSettings();
      diagnostics['notification_permission'] = settings.authorizationStatus.toString();
    } catch (e) {
      diagnostics['notification_permission_error'] = e.toString();
    }

    // Check Firestore tokens
    if (AuthService.me != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(AuthService.me!.uid)
            .get();
        if (userDoc.exists) {
          final fcmTokens = userDoc.data()?['fcm_tokens'] as List? ?? [];
          diagnostics['fcm_tokens_in_firestore'] = fcmTokens.length;
        }
      } catch (e) {
        diagnostics['firestore_check_error'] = e.toString();
      }
    }

    debugPrint('🔍 FCM Diagnostics: $diagnostics');
    return diagnostics;
  }
}
