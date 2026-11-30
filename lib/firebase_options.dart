// File sementara agar project dapat dianalisis sebelum konfigurasi Firebase.
// Jalankan `flutterfire configure` setelah membuat project Firebase.
// FlutterFire CLI akan mengganti file ini dengan konfigurasi project milikmu.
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
      default:
        throw UnsupportedError(
          'Platform ini belum dikonfigurasi. Jalankan flutterfire configure.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCPiL1ASTcHjZpkDY0rDGxW7pDA5jrpNNk',
    appId: '1:285491595834:android:c3e34ed91d90f66d884303',
    messagingSenderId: '285491595834',
    projectId: 'dayflow-b7449',
    storageBucket: 'dayflow-b7449.firebasestorage.app',
  );
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCVAV515ETHD2Gd07rES8Rr9TZL8OadnmI',
    appId: '1:285491595834:web:e3844b461d10a4c8884303',
    messagingSenderId: '285491595834',
    projectId: 'dayflow-b7449',
    authDomain: 'dayflow-b7449.firebaseapp.com',
    storageBucket: 'dayflow-b7449.firebasestorage.app',
  );
}
