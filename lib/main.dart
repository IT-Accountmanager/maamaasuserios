import 'package:firebase_core/firebase_core.dart';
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

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught zone error: $error');
    debugPrintStack(stackTrace: stack);
    return true;
  };

  int userId = 0;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('userId') ?? 0;

    await dotenv.load(fileName: ".env");

    await FCMService().initFCM(); // 🔥 MOVE HERE
  } catch (e, st) {
    debugPrint('Startup init failed: $e');
    debugPrintStack(stackTrace: st);
  }

  runApp(
    ProviderScope(
      overrides: [userIdProvider.overrideWithValue(userId)],
      child: const MyApp(),
    ),
  );
}

Future<void> _initNotificationsSafely() async {
  try {
    await FCMService().initFCM();
  } catch (e, st) {
    debugPrint('FCM init failed: $e');
    debugPrintStack(stackTrace: st);
  }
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
