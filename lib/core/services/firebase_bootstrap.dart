import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Initializes Firebase safely when platform config (`google-services.json`,
/// `GoogleServiceInfo.plist`, or `firebase_options.dart`) is present.
///
/// If Firebase is not configured yet (or running on Linux desktop where
/// Firebase C++ SDK is not configured), [isReady] stays `false` and the app
/// transparently uses offline Hive storage without crashing.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _isReady = false;

  static bool get isReady => _isReady;

  /// Current authenticated user ID when Firebase is active, or local fallback ID.
  static String get currentUserId {
    if (_isReady) {
      return FirebaseAuth.instance.currentUser?.uid ?? 'local_user';
    }
    return 'local_user';
  }

  static Future<void> initIfConfigured() async {
    if (_isReady) return;

    // Firebase FlutterFire plugins target Android, iOS, macOS, Web, Windows.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
      _isReady = false;
      return;
    }

    try {
      await Firebase.initializeApp();
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) {
        await auth.signInAnonymously();
      }
      _isReady = true;
    } catch (e) {
      // No Firebase config present yet (e.g. before running `flutterfire configure`).
      debugPrint('Firebase not configured yet, using local Hive fallback: $e');
      _isReady = false;
    }
  }
}
