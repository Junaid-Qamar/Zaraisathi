import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore keeps a local database and queues offline writes itself.
/// This service only asks whether that queue has reached the server.
abstract class SyncService {
  Future<bool> waitForUpload();
}

class FirestoreSyncService implements SyncService {
  @override
  Future<bool> waitForUpload() async {
    try {
      await FirebaseFirestore.instance
          .waitForPendingWrites()
          .timeout(const Duration(seconds: 8));
      return true;
    } catch (_) {
      return false;
    }
  }
}
