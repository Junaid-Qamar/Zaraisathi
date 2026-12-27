import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Abstract so tests can use a fake instead of a real Firebase project.
abstract class FirebaseService {
  Future<void> initialize();
}

class FirebaseServiceImpl implements FirebaseService {
  @override
  Future<void> initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Local database for offline use (off by default on the web).
    FirebaseFirestore.instance.settings =
        const Settings(persistenceEnabled: true);
  }
}
