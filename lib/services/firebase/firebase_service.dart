import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import '../ai/ai_app_check.dart';

abstract class FirebaseService {
  Future<void> initialize();
}

class FirebaseServiceImpl implements FirebaseService {
  @override
  Future<void> initialize() async {
    const emulators = bool.fromEnvironment('USE_EMULATORS');
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    prepareWebAiAppCheck();
    if (Firebase.apps.isEmpty) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android &&
          !emulators && projectId.isEmpty) {
        // The existing Android google-services.json supplies native options.
        await Firebase.initializeApp();
      } else {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    }
    final database = FirebaseFirestore.instance;
    const shared = bool.fromEnvironment('SHARED_DEVICE');
    database.settings = const Settings(persistenceEnabled: !shared);
    if (emulators) {
      final host = const String.fromEnvironment('EMULATOR_HOST',
          defaultValue: '');
      final resolvedHost = host.isNotEmpty
          ? host
          : (kIsWeb || defaultTargetPlatform != TargetPlatform.android
              ? 'localhost'
              : '10.0.2.2');
      await FirebaseAuth.instance.useAuthEmulator(resolvedHost, 9099);
      database.useFirestoreEmulator(resolvedHost, 8080);
      await FirebaseStorage.instance.useStorageEmulator(resolvedHost, 9199);
    }
    // Settings must be set before any document is read.
    // Avoid leaving cached profiles on explicitly shared devices.
    if (kIsWeb && shared) {
      await FirebaseAuth.instance.setPersistence(Persistence.SESSION);
    }
  }
}
