import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_size/flutter_keyboard_size.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/algolia_search_client.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/utils/localization/localization_manager.dart';
import 'package:spectraven/firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:spectraven/core/utils/router/router_manager.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:go_router/go_router.dart';
import 'package:reown_appkit/reown_appkit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timeago/timeago.dart' as timeago;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await dotenv.load();
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  Stripe.publishableKey = dotenv.env['STRIPE_PUBLISHABLE_KEY']!;
  Stripe.merchantIdentifier = dotenv.env['STRIPE_MERCHANT_ID'];
  Stripe.instance.applySettings();

  timeago.setLocaleMessages('en', MyCustomMessages());

  final sharedPreferences = await SharedPreferences.getInstance();
  final isNew = sharedPreferences.getBool('isNew') ?? true;
  if (isNew) {
    sharedPreferences.setBool('isNew', false);
  }
  runApp(LocalizationManager(child: MyApp(isNew: isNew)));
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
  const MyApp({super.key, required this.isNew});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late GoRouter routerConfig;
  User? lastUser;
  @override
  void initState() {
    super.initState();
    routerConfig = RouterManager.getRouter(widget.isNew);
    // DeepLinkHandler.initListener();
    // FirebaseAuth.instance.authStateChanges().listen((user) {
    //   if (user != lastUser && user == null) {
    //     context.go(Routes.login.path);
    //   }
    //   lastUser = user;
    // });
  }

  @override
  Future<void> didChangeDependencies() async {
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    return ReownAppKitModalTheme(
        child: KeyboardSizeProvider(
            child: IconTheme(
                data: CupertinoIconThemeData(color: ColorConstants.icon),
                child: CupertinoApp.router(
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    locale: context.locale,
                    theme: CupertinoThemeData(
                        scaffoldBackgroundColor: ColorConstants.backgroundColor,
                        primaryColor: ColorConstants.primaryBlue,
                        barBackgroundColor: Colors.transparent,
                        textTheme: CupertinoTextThemeData(
                          textStyle: TextStyle(color: ColorConstants.typo),
                          navActionTextStyle:
                              TextStyle(color: ColorConstants.typo),
                          navTitleTextStyle: TextStyles.h4
                              .copyWith(color: ColorConstants.typo),
                        )),
                    title: 'SpectraVen',
                    debugShowCheckedModeBanner: false,
                    routerConfig: routerConfig,
                    builder: (context, widget) {
                      return Stack(children: [
                        widget!,
                        ValueListenableBuilder(
                            valueListenable: AppHelper.showLoading,
                            builder: (context, showWidget, child) {
                              return showWidget
                                  ? const LoadingOverlayWithBackdrop()
                                  : const SizedBox.shrink();
                            })
                      ]);
                    }))));
  }
}
