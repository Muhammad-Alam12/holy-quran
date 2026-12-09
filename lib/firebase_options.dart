// Firebase options for project tawalla-quran-8575d (same values as
// android/app/google-services.json).
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Firebase is only configured for Android (tawalla-quran-8575d).',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAFVYNEPKtR0_JgwOfofjMJ8DSxGc_03n8',
    appId: '1:366626776117:android:36218dda7c77ff4b173d7c',
    messagingSenderId: '366626776117',
    projectId: 'tawalla-quran-8575d',
    storageBucket: 'tawalla-quran-8575d.firebasestorage.app',
  );
}
