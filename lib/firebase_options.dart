// This placeholder is intentionally not a set of real Firebase credentials.
// Run flutterfire configure --out=lib/firebase_options.dart to replace it.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (const bool.fromEnvironment('USE_EMULATORS')) {
      return const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: kIsWeb ? '1:123456789:web:demo' : '1:123456789:android:demo',
        messagingSenderId: '123456789',
        projectId: 'demo-zaraisaathi',
        storageBucket: 'demo-zaraisaathi.appspot.com',
        authDomain: 'demo-zaraisaathi.firebaseapp.com',
      );
    }
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const androidApp = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
    const webApp = String.fromEnvironment('FIREBASE_WEB_APP_ID');
    const sender = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
    const bucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
    const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
    final appId = kIsWeb ? webApp : androidApp;
    if (projectId.isEmpty ||
        apiKey.isEmpty ||
        appId.isEmpty ||
        sender.isEmpty ||
        bucket.isEmpty) {
      throw StateError(
        'Firebase configuration is missing. Follow README.md to connect Firebase, or launch with --dart-define=DEMO_MODE=true.',
      );
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: sender,
      projectId: projectId,
      storageBucket: bucket,
      authDomain:
          kIsWeb
              ? (authDomain.isEmpty ? '$projectId.firebaseapp.com' : authDomain)
              : null,
    );
  }
}
