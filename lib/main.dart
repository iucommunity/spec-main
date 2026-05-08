import 'dart:async';
import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_size/flutter_keyboard_size.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/theme.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/utils/localization/localization_manager.dart';
import 'package:spectraven/firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/connectivity_service.dart';
import 'package:spectraven/core/utils/router/router_manager.dart' as router_manager;
import 'package:spectraven/core/services/notification_service.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:go_router/go_router.dart';
// reown_appkit import removed along with the blockchain layer.
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timeago/timeago.dart' as timeago;

// Top-level handler for background FCM messages (app closed/terminated)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 Background message handler triggered');
  debugPrint('📬 Background message: ${message.notification?.title}');
  debugPrint('Data: ${message.data}');
  // Message will be handled by system notification - just log it
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error handling for Flutter framework errors
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Flutter error: ${details.exceptionAsString()}');
  };

  // Global error handling for async errors
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled platform error: $error\n$stack');
    return true;
  };

  // Firebase must init first (other services depend on it)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register background FCM handler for messages when app is closed/backgrounded
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  debugPrint('✅ FCM background message handler registered');

  // Initialize Firebase App Check
  // Use Debug Provider for testing (emulator + debug builds)
  // Use PlayIntegrity (Android) / AppAttest (iOS) for production
  debugPrint('🔍 Initializing App Check...');
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
      appleProvider: kDebugMode
          ? AppleProvider.debug
          : AppleProvider.appAttest,
    );
    debugPrint('✅ App Check initialized successfully (${kDebugMode ? 'DEBUG' : 'PRODUCTION'} mode)');

    // Enable token auto-refresh to keep tokens valid
    await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
    debugPrint('✅ App Check token auto-refresh enabled');

    // Get current token to verify it's working
    try {
      final token = await FirebaseAppCheck.instance.getToken();
      if (token != null) {
        debugPrint('🔑 App Check token obtained (length: ${token.length})');
        debugPrint('🔑 Token preview: ${token.substring(0, 50)}...');
      } else {
        debugPrint('⚠️ App Check token is null');
      }
    } catch (e) {
      debugPrint('⚠️ Could not get App Check token: $e');
    }

    // Give App Check a moment to be ready before making cloud function calls
    await Future.delayed(const Duration(milliseconds: 500));
  } catch (e) {
    debugPrint('❌ App Check initialization failed: $e');
    // Log but don't crash - allow app to continue
  }

  // Parallelize independent initialization
  final results = await Future.wait([
    dotenv.load(),
    EasyLocalization.ensureInitialized(),
    ConnectivityService.instance.init(),
    SharedPreferences.getInstance(),
  ]);

  // Extract results with named variables to avoid magic indices
  final sharedPreferences = results[3] as SharedPreferences;

  // Check profile completion for logged-in users
  String? initialRoute;
  if (FirebaseAuth.instance.currentUser != null) {
    initialRoute = await AuthService.getPostLoginRoute();
  }

  Stripe.publishableKey = dotenv.env['STRIPE_PUBLISHABLE_KEY']!;
  Stripe.merchantIdentifier = dotenv.env['STRIPE_MERCHANT_ID'];
  Stripe.instance.applySettings();

  timeago.setLocaleMessages('en', MyCustomMessages());
  final isNew = sharedPreferences.getBool('isNew') ?? true;
  if (isNew) {
    sharedPreferences.setBool('isNew', false);
  }
  runApp(LocalizationManager(child: MyApp(isNew: isNew, initialRoute: initialRoute)));
}

class MyCustomMessages implements timeago.LookupMessages {
  @override
  String prefixAgo() => '';
  @override
  String prefixFromNow() => '';
  @override
  String suffixAgo() => '';
  @override
  String suffixFromNow() => '';
  @override
  String lessThanOneMinute(int seconds) => 'now';
  @override
  String aboutAMinute(int minutes) => '${minutes}m';
  @override
  String minutes(int minutes) => '${minutes}m';
  @override
  String aboutAnHour(int minutes) => '${minutes}m';
  @override
  String hours(int hours) => '${hours}h';
  @override
  String aDay(int hours) => '${hours}h';
  @override
  String days(int days) => '${days}d';
  @override
  String aboutAMonth(int days) => '${days}d';
  @override
  String months(int months) => '${months}mo';
  @override
  String aboutAYear(int year) => '${year}y';
  @override
  String years(int years) => '${years}y';
  @override
  String wordSeparator() => ' ';
}

class MyApp extends StatefulWidget {
  final bool isNew;
  final String? initialRoute;
  const MyApp({super.key, required this.isNew, this.initialRoute});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late GoRouter routerConfig;
  User? lastUser;

  @override
  void initState() {
    super.initState();
    routerConfig = router_manager.RouterManager.getRouter(widget.isNew, initialRoute: widget.initialRoute);
    // Initialize notifications with the router's navigator key
    Future.delayed(const Duration(milliseconds: 100), () {
      NotificationService().initialize(navKey: router_manager.RouterManager.rootNavigatorKey);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    // Used to be wrapped in ReownAppKitModalTheme — removed along with
    // the blockchain layer. KeyboardSizeProvider is now the outermost
    // ancestor, which it already was beneath that theme.
    return KeyboardSizeProvider(
        child: IconTheme(
                data: const IconThemeData(color: AppColors.icon),
                child: MaterialApp.router(
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    locale: context.locale,
                    theme: AppTheme.materialTheme,
                    title: 'SpectraVen',
                    debugShowCheckedModeBanner: false,
                    routerConfig: routerConfig,
                    builder: (context, widget) {
                      // Scale text relative to a 412dp design baseline (Android).
                      // Smaller iPhones (375dp etc.) get proportionally smaller text.
                      final screenWidth = MediaQuery.sizeOf(context).width;
                      const designWidth = 412.0;
                      final scale = (screenWidth / designWidth).clamp(0.85, 1.0);

                      return MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(scale),
                        ),
                        child: Stack(children: [
                        widget!,
                        // Offline banner
                        ValueListenableBuilder<bool>(
                            valueListenable:
                                ConnectivityService.instance.isOnline,
                            builder: (context, online, child) {
                              if (online) return const SizedBox.shrink();
                              return Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: SafeArea(
                                  bottom: false,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 6),
                                    color: AppColors.error,
                                    child: const Text(
                                      'No internet connection',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                        // Loading overlay
                        ValueListenableBuilder(
                            valueListenable: AppHelper.showLoading,
                            builder: (context, showWidget, child) {
                              return showWidget
                                  ? const LoadingOverlayWithBackdrop()
                                  : const SizedBox.shrink();
                            })
                      ]),
                      );
                    })));
  }
}
