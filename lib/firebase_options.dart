import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return web;
      default:
        return windows;
    }
  }

  // =============================================
  // ⚠️ GANTI VALUES INI DENGAN CONFIG FIREBASE KAMU!
  // Ambil dari: Firebase Console > Project Settings > Your Apps
  // =============================================

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDd8VyvxAVu0_4gSnr4UdN-ESWnbYU3b60',
    appId: '1:298278304220:android:8495c192a2307fc94c7719',
    messagingSenderId: '298278304220',
    projectId: 'kopi-gerobak',
    storageBucket: 'kopi-gerobak.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCvwbN-FoW2O4nLosUNgUcTVLaW2c_byEo',
    appId: '1:298278304220:ios:c7a4c25f7f91213f4c7719',
    messagingSenderId: '298278304220',
    projectId: 'kopi-gerobak',
    storageBucket: 'kopi-gerobak.firebasestorage.app',
    iosBundleId: 'id.kopigerobak.kopiGerobak',
  );
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCaqKDO4SH1ZVtoDLt7-jRCE5LA9EQPnpk',
    appId: '1:298278304220:web:0f5b8d9ae47fa3a54c7719',
    messagingSenderId: '298278304220',
    projectId: 'kopi-gerobak',
    authDomain: 'kopi-gerobak.firebaseapp.com',
    storageBucket: 'kopi-gerobak.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCvwbN-FoW2O4nLosUNgUcTVLaW2c_byEo',
    appId: '1:298278304220:ios:c7a4c25f7f91213f4c7719',
    messagingSenderId: '298278304220',
    projectId: 'kopi-gerobak',
    storageBucket: 'kopi-gerobak.firebasestorage.app',
    iosBundleId: 'id.kopigerobak.kopiGerobak',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCaqKDO4SH1ZVtoDLt7-jRCE5LA9EQPnpk',
    appId: '1:298278304220:web:903705cffdbfa8ed4c7719',
    messagingSenderId: '298278304220',
    projectId: 'kopi-gerobak',
    authDomain: 'kopi-gerobak.firebaseapp.com',
    storageBucket: 'kopi-gerobak.firebasestorage.app',
  );
}
