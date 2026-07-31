import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maamaas/screens/screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:maamaas/providers/provider.dart';
import 'Services/fcmservice/fcm_services.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'dart:async';
import 'dart:ui';

const String kPendingReferralCodeKey = 'pending_referral_code';
const String kPendingCampaignIdKey = 'pending_campaign_id';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Firebase initialized: ${Firebase.apps.length}');
  debugPrint('Firebase app name: ${Firebase.app().name}');
}

Future<void> initDeepLinks() async {
  try {
    final appLinks = AppLinks();

    final initialUri = await appLinks.getInitialLink();

    if (initialUri != null) {
      await _handleDeepLink(initialUri);
    }

    appLinks.uriLinkStream.listen(
          (uri) async {
        await _handleDeepLink(uri);
      },
      onError: (e) {
        debugPrint('Deep link stream error: $e');
      },
    );
  } catch (e) {
    debugPrint('Deep link init error: $e');
  }
}

Future<void> _handleDeepLink(Uri uri) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    debugPrint("🔥 DEEP LINK RECEIVED");
    debugPrint("🔥 URI: $uri");

    // Referral
    final referralCode = uri.queryParameters['referralCode'];

    if (referralCode != null && referralCode.isNotEmpty) {
      await prefs.setString(kPendingReferralCodeKey, referralCode);
      debugPrint("🎁 Referral: $referralCode");

      return;
    }

    // Campaign
    final campaignId = uri.queryParameters['campaignId'];

    if (campaignId != null && campaignId.isNotEmpty) {
      await prefs.setInt(kPendingCampaignIdKey, int.parse(campaignId));

      debugPrint('Campaign saved: $campaignId');
    }
  } catch (e) {
    debugPrint('Handle deep link error: $e');
  }
}

final RouteObserver<ModalRoute<void>> routeObserver =
RouteObserver<ModalRoute<void>>();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // FlutterError.onError = (FlutterErrorDetails details) {
  //   FlutterError.presentError(details);
  //   debugPrint('FlutterError: ${details.exceptionAsString()}');
  // };
  // FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  // PlatformDispatcher.instance.onError = (error, stack) {
  //   debugPrint('Uncaught zone error: $error');
  //   debugPrintStack(stackTrace: stack);
  //   return true;
  // };
  // PlatformDispatcher.instance.onError = (error, stack) {
  //   FirebaseCrashlytics.instance.recordError(
  //     error,
  //     stack,
  //     fatal: true,
  //   );
  //   return true;
  // };

  int userId = 0;


  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await initDeepLinks();

    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('userId') ?? 0;

    await dotenv.load(fileName: ".env");

    await FCMService().initFCM(); // 🔥 MOVE HERE
    // } catch (e, st) {
    //   debugPrint('Startup init failed: $e');
    //   debugPrintStack(stackTrace: st);
    // }
  } catch (e, st) {
    debugPrint('Firebase init failed: $e');
    debugPrintStack(stackTrace: st);
  }

  // runApp(
  //   ProviderScope(
  //     overrides: [userIdProvider.overrideWithValue(userId)],
  //     child: const MyApp(),
  //   ),
  // );
  runZonedGuarded(
        () {
      runApp(
        ProviderScope(
          overrides: [userIdProvider.overrideWithValue(userId)],
          child: const MyApp(),
        ),
      );
    },
        (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: "Maamaas",
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFB15DC6),
            ),
            useMaterial3: true,
          ),
          navigatorObservers: [routeObserver],
          home: const SplashScreen(),
        );
      },
    );
  }
}