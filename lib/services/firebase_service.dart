import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

class FirebaseService {
  static bool isInitialized = false;

  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } else {
        Firebase.app();
      }
      isInitialized = true;
      debugPrint('[FirebaseService] Firebase initialized with DefaultFirebaseOptions.');
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        isInitialized = true;
        debugPrint('[FirebaseService] Firebase default app already initialized.');
      } else {
        isInitialized = false;
        debugPrint('[FirebaseService] FirebaseException during init: $e');
      }
    } catch (e) {
      isInitialized = Firebase.apps.isNotEmpty;
      debugPrint('[FirebaseService] Firebase initialization error: $e');
    }
  }
}
