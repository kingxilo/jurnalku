import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/menu_provider.dart';
import 'core/providers/transaction_provider.dart';
import 'core/providers/cart_provider.dart';
import 'core/providers/seller_provider.dart';
import 'core/providers/stock_provider.dart';
import 'features/auth/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Non-blocking UI system chrome styling
  if (!kIsWeb) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  // Parallelize critical services initialization to minimize cold start latency
  await Future.wait([
    Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).catchError((e) {
      debugPrint('Firebase initialization warning: $e');
      return Firebase.app();
    }),
    initializeDateFormatting('id_ID', null).catchError((e) {
      debugPrint('Date formatting initialization warning: $e');
    }),
  ]);

  runApp(const KopiGerobakApp());
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class KopiGerobakApp extends StatelessWidget {
  const KopiGerobakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, MenuProvider>(
          create: (_) => MenuProvider(),
          update: (_, auth, menu) => menu!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, TransactionProvider>(
          create: (_) => TransactionProvider(),
          update: (_, auth, tx) => tx!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, CartManagementProvider>(
          create: (_) => CartManagementProvider(),
          update: (_, auth, cart) => cart!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, SellerProvider>(
          create: (_) => SellerProvider(),
          update: (_, auth, seller) => seller!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, StockProvider>(
          create: (_) => StockProvider(),
          update: (_, auth, stock) => stock!..updateAuth(auth),
        ),
      ],
      child: MaterialApp(
        scrollBehavior: AppScrollBehavior(),
        title: 'Jurnalku',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final clampedScaler = mq.textScaler.clamp(
            minScaleFactor: 0.90,
            maxScaleFactor: 1.12,
          );
          return MediaQuery(
            data: mq.copyWith(textScaler: clampedScaler),
            child: child ?? const SizedBox.shrink(),
          );
        },
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('id', 'ID'),
          Locale('en', 'US'),
        ],
        locale: const Locale('id', 'ID'),
        home: const SplashScreen(),
      ),
    );
  }
}

/// Backward compatibility alias
typedef KopiJurnalApp = KopiGerobakApp;
