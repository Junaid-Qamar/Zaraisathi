import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../core/models.dart';
import 'backend.dart';

class FirebaseBackend implements Backend {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore db = FirebaseFirestore.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;
  final StreamController<String> writeErrors =
      StreamController<String>.broadcast();

  Future<void> initialize() async {
    if (const bool.fromEnvironment('USE_EMULATORS')) {
      const configuredHost = String.fromEnvironment('EMULATOR_HOST');
      final host =
          configuredHost.isNotEmpty
              ? configuredHost
              : (kIsWeb ? 'localhost' : '10.0.2.2');
      await auth.useAuthEmulator(host, 9099);
      db.useFirestoreEmulator(host, 8080);
      await storage.useStorageEmulator(host, 9199);
    }
    // Android enables persistence by default. Web explicitly opts into a
    // persistent cache; this requires a browser that supports IndexedDB.
    if (kIsWeb) {
      if (const bool.fromEnvironment('SHARED_DEVICE')) {
        await auth.setPersistence(Persistence.SESSION);
        return;
      }
      try {
        // Keep synchronized multi-tab caching on the supported FlutterFire 5.x API.
        // The replacement Settings API does not expose the same tab option.
        // ignore: deprecated_member_use
        await db.enablePersistence(
          const PersistenceSettings(synchronizeTabs: true),
        );
      } on FirebaseException catch (_) {
        debugPrint(
          'Persistent web cache is unavailable; using Firestore memory cache.',
        );
      }
    }
    // Android's native Firestore SDK uses disk persistence by default.
    // Do not replace emulator host settings after connecting to an emulator.
  }

  @override
  bool get demo => false;
  @override
  String? get currentEmail => auth.currentUser?.email;
  @override
  Stream<String?> get session =>
      auth.authStateChanges().map((user) => user?.uid);
  DocumentReference<Map<String, dynamic>> userRef(String uid) =>
      db.collection('users').doc(uid);
  @override
  Stream<Profile?> profile(String uid) => userRef(uid).snapshots().map(
    (doc) => doc.exists ? Profile.fromMap(doc.id, doc.data()!) : null,
  );
  @override
  Future<void> login(String email, String password) async {
    await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> register(
    String email,
    String password,
    String name,
    String district,
    String phone,
    Role requestedRole,
  ) async {
    await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await completeProfile(name, district, phone, requestedRole);
  }

  @override
  Future<void> completeProfile(
    String name,
    String district,
    String phone,
    Role role,
  ) async {
    final user = auth.currentUser;
    if (user == null) throw StateError('Sign in first.');
    if (role == Role.admin) {
      throw StateError('Administrator access cannot be self-assigned.');
    }
    final ref = userRef(user.uid);
    await db.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      if (existing.exists) return;
      transaction.set(
        ref,
        Profile(
          id: user.uid,
          name: name.trim(),
          email: user.email ?? '',
          phone: phone.trim(),
          district: district.trim(),
          requestedRole: role,
          requestStatus: role == Role.farmer ? 'none' : 'pending',
        ).toMap(),
      );
    });
  }

  @override
  Future<void> resetPassword(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> logout() => auth.signOut();
  @override
  Future<void> updateProfile(
    Profile profile,
    String name,
    String district,
    String phone,
  ) async {
    final batch = db.batch();
    batch.update(userRef(profile.id), {
      'name': name.trim(),
      'district': district.trim(),
      'phone': phone.trim(),
    });
    if (profile.role == Role.advisor) {
      batch.set(db.collection('staff').doc(profile.id), {
        'name': name.trim(),
        'district': district.trim(),
        'role': 'advisor',
      });
    }
    await batch.commit();
  }

  CollectionReference<Map<String, dynamic>> recordRef(
    String owner,
    RecordKind kind,
  ) => userRef(owner).collection(kind.name);
  Stream<SnapshotData<Entry>> entries(Query<Map<String, dynamic>> query) =>
      query
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => SnapshotData(
              snapshot.docs
                  .map(
                    (doc) => Entry(
                      doc.id,
                      doc.data().map(
                        (key, value) => MapEntry(
                          key,
                          value is Timestamp ? value.toDate() : value,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              fromCache: snapshot.metadata.isFromCache,
              pending: snapshot.metadata.hasPendingWrites,
            ),
          );
  @override
  Stream<SnapshotData<Entry>> records(String owner, RecordKind kind) =>
      entries(recordRef(owner, kind).orderBy('updatedAt', descending: true));
  // Firestore applies writes locally before server acknowledgement. Queue them
  // without blocking a farmer on an unavailable network; surface errors when
  // the server rejects the write.
  Future<void> _queue(Future<void> operation) async {
    unawaited(
      operation.catchError((Object error) {
        writeErrors.add(friendlyError(error));
      }),
    );
  }

  @override
  Future<void> saveRecord(
    String owner,
    RecordKind kind,
    Map<String, dynamic> data, {
    String? id,
  }) {
    final ref =
        id == null
            ? recordRef(owner, kind).doc()
            : recordRef(owner, kind).doc(id);
    return _queue(
      ref.set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
        if (id == null) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
    );
  }

  @override
  Future<void> deleteRecord(String owner, RecordKind kind, String id) =>
      _queue(recordRef(owner, kind).doc(id).delete());
  @override
  Future<String> uploadPhoto(
    String owner,
    Uint8List data,
    String mimeType,
  ) async {
    if (data.length > 5 * 1024 * 1024 ||
        !['image/jpeg', 'image/png', 'image/webp'].contains(mimeType)) {
      throw StateError('Select a JPG, PNG or WebP image under 5 MB.');
    }
    final extension = mimeType.split('/').last;
    final ref = storage.ref(
      'farmPhotos/$owner/${DateTime.now().microsecondsSinceEpoch}.$extension',
    );
    await ref.putData(data, SettableMetadata(contentType: mimeType));
    return ref.fullPath; // Never publish bearer-token download URLs.
  }

  @override
  Future<Uint8List?> loadPhoto(String path) =>
      storage.ref(path).getData(5 * 1024 * 1024);
  @override
  Stream<SnapshotData<Profile>> users({String? facilitatorId}) {
    Query<Map<String, dynamic>> q = db.collection('users');
    if (facilitatorId != null) {
      q = q.where('facilitatorId', isEqualTo: facilitatorId);
    }
    return q
        .snapshots(includeMetadataChanges: true)
        .map(
          (s) => SnapshotData(
            s.docs.map((d) => Profile.fromMap(d.id, d.data())).toList(),
            fromCache: s.metadata.isFromCache,
            pending: s.metadata.hasPendingWrites,
          ),
        );
  }

  @override
  Stream<SnapshotData<Entry>> advisors() =>
      entries(db.collection('staff').where('role', isEqualTo: 'advisor'));
  @override
  Future<void> setRole(Profile target, Role role, String requestStatus) async {
    final batch = db.batch();
    batch.update(userRef(target.id), {
      'role': role.name,
      'requestStatus': requestStatus,
      if (role != Role.farmer) 'facilitatorId': '',
    });
    final directory = db.collection('staff').doc(target.id);
    if (role == Role.advisor) {
      batch.set(directory, {
        'name': target.name,
        'role': role.name,
        'district': target.district,
      });
    } else {
      batch.delete(directory);
    }
    await batch.commit();
  }

  @override
  Future<void> assignFacilitator(Profile farmer, String facilitatorId) =>
      userRef(farmer.id).update({'facilitatorId': facilitatorId});
  @override
  Stream<SnapshotData<Entry>> consultations(Profile user) {
    final all = db.collection('consultations');
    if (user.role == Role.advisor) {
      return entries(all.where('advisorId', isEqualTo: user.id));
    }
    if (user.role == Role.farmer) {
      return entries(all.where('farmerId', isEqualTo: user.id));
    }
    return Stream.value(const SnapshotData([]));
  }

  @override
  Future<void> createConsultation(
    Profile user,
    String advisorId,
    String advisorName,
    String subject,
    String message,
  ) {
    final thread = db.collection('consultations').doc();
    final batch = db.batch();
    batch.set(thread, {
      'farmerId': user.id,
      'farmerName': user.name,
      'advisorId': advisorId,
      'advisorName': advisorName,
      'subject': subject.trim(),
      'status': 'Open',
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(thread.collection('messages').doc(), {
      'senderId': user.id,
      'text': message.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return _queue(batch.commit());
  }

  DocumentReference<Map<String, dynamic>> consultationRef(String id) =>
      db.collection('consultations').doc(id);
  @override
  Stream<SnapshotData<Entry>> messages(String consultationId) => entries(
    consultationRef(consultationId).collection('messages').orderBy('createdAt'),
  );
  @override
  Future<void> sendMessage(Profile user, String consultationId, String text) {
    final thread = consultationRef(consultationId);
    final b = db.batch();
    b.set(thread.collection('messages').doc(), {
      'senderId': user.id,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    b.update(thread, {'updatedAt': FieldValue.serverTimestamp()});
    return _queue(b.commit());
  }

  @override
  Future<void> resolveConsultation(String consultationId) => _queue(
    consultationRef(
      consultationId,
    ).update({'status': 'Resolved', 'updatedAt': FieldValue.serverTimestamp()}),
  );
}
