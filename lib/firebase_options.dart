import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps,
/// generated from `android/app/google-services.json` (project: `fuel-subsidy-system`).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return android;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC6MDnIt6poCIipcUcCpz5W9BxJmiQ3QtQ',
    appId: '1:565975883235:android:57a1f3d47db8c8691514d6',
    messagingSenderId: '565975883235',
    projectId: 'fuel-subsidy-system',
    storageBucket: 'fuel-subsidy-system.firebasestorage.app',
  );
}
