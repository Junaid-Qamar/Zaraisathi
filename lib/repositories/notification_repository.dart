import 'package:cloud_firestore/cloud_firestore.dart';

/// An irrigation or village alert persisted by the optional backend scheduler.
class WaterAlertItem {
  const WaterAlertItem(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  bool get read => data['read'] == true;
  String get type => data['type'] is String ? data['type'] as String : '';
  DateTime? get createdAt => (data['createdAt'] is Timestamp)
    ? (data['createdAt'] as Timestamp).toDate() : null;
}

abstract class NotificationRepository {
  Stream<Map<String, dynamic>> watchPreferences(String uid);
  Stream<List<WaterAlertItem>> watchWaterAlerts(String uid);
  Future<void> savePreferences(String uid, {required bool enabled, required bool email, required String language});
  Future<void> markWaterRead(String uid, String alertId);
}

/// Chat updates come directly from conversation streams; persisted water
/// notifications are deliberately separate to avoid duplicate chat notices.
class FirestoreNotificationRepository implements NotificationRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  DocumentReference<Map<String, dynamic>> _settings(String uid) =>
      _db.collection('water_preferences').doc(uid);
  CollectionReference<Map<String, dynamic>> _alerts(String uid) =>
      _db.collection('users').doc(uid).collection('water_alerts');

  @override
  Stream<Map<String, dynamic>> watchPreferences(String uid) =>
      _settings(uid).snapshots().map((s) => s.data() ?? <String, dynamic>{});

  @override
  Stream<List<WaterAlertItem>> watchWaterAlerts(String uid) =>
      _alerts(uid).orderBy('createdAt', descending: true).limit(50).snapshots()
        .map((s) => [
          for (final doc in s.docs)
            if (!['reply', 'question'].contains(doc.data()['type']))
              WaterAlertItem(doc.id, doc.data()),
        ]);

  @override
  Future<void> savePreferences(String uid, {required bool enabled, required bool email,
      required String language}) => _db.runTransaction<void>((tx) async {
    tx.set(_settings(uid), {'enabled': enabled, 'email': email, 'language': language,
      'updatedAt': FieldValue.serverTimestamp()});
  }, timeout: const Duration(seconds: 20));

  @override
  Future<void> markWaterRead(String uid, String alertId) =>
      _db.runTransaction<void>((tx) async {
        final ref = _alerts(uid).doc(alertId);
        final doc = await tx.get(ref);
        if (doc.exists && doc.data()?['read'] != true) tx.update(ref, {'read': true});
      }, timeout: const Duration(seconds: 20));
}
