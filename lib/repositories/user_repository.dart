import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';
import 'firestore_write.dart';
import 'stamps.dart';

abstract class UserRepository {
  /// Emits the profile, or null when the server confirms there is none.
  Stream<UserModel?> watchProfile(String uid);
  Future<UserModel?> fetchProfile(String uid);

  Future<void> createProfile(AuthUser user, ProfileDetails details,
      UserRole role);

  Future<void> updateProfile(String uid, ProfileDetails details);

  /// All users, or those where [field] equals [value].
  Stream<List<UserModel>> watchUsers(String? field, String? value);
  Future<void> registerManagedFarmer(ProfileDetails details);
  Future<void> setAdvisor(String farmerId, String advisorId);
  Future<void> assignFacilitator(String farmerId, String facilitatorId);
  Future<void> setAccountStatus(UserModel user, AccountStatus status);
  Future<void> adminUpdate(String uid, Map<String, dynamic> details);
  Future<void> setRole(UserModel user, UserRole role);

  /// Removes the profile and all records of one user.
  Future<void> deleteUserData(String uid);
}

class FirestoreUserRepository implements UserRepository {
  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  @override
  Stream<UserModel?> watchProfile(String uid) {
    return _users
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        // Offline with an empty cache does not prove the profile is missing.
        .where((doc) => doc.exists || !doc.metadata.isFromCache)
        .map((doc) =>
            doc.exists ? UserModel.fromMap(doc.id, doc.data()!) : null);
  }

  @override
  Future<UserModel?> fetchProfile(String uid) async {
    final doc = await _users.doc(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return doc.exists ? UserModel.fromMap(doc.id, doc.data()!) : null;
  }

  @override
  Future<void> createProfile(
      AuthUser user, ProfileDetails details, UserRole role) {
    return _users.doc(user.uid).set({
      ...details.toMap(),
      'email': user.email,
      'role': role.name,
      // Farmers start at once; other roles wait for an administrator.
      'status': (role == UserRole.farmer
              ? AccountStatus.active
              : AccountStatus.pending)
          .name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': user.uid,
      'updatedBy': user.uid,
    });
  }

  @override
  Future<void> updateProfile(String uid, ProfileDetails details) {
    return _users.doc(uid).update({
      ...details.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    });
  }

  @override
  Stream<List<UserModel>> watchUsers(String? field, String? value) {
    final query =
        field == null ? _users : _users.where(field, isEqualTo: value);
    return query.snapshots().map((result) => [
          for (final doc in result.docs)
            UserModel.fromMap(doc.id, doc.data()),
        ]..sort((a, b) => a.name.compareTo(b.name)));
  }

  void _log(WriteBatch batch, String action, String target) {
    batch.set(FirebaseFirestore.instance.collection('activity_logs').doc(), {
      'title': action,
      'detail': target,
      'tag': '',
      ...stamps(isNew: true),
    });
  }

  @override
  Future<void> registerManagedFarmer(ProfileDetails details) {
    final batch = FirebaseFirestore.instance.batch();
    final doc = _users.doc();
    final mine = stamps(isNew: true);
    batch.set(doc, {
      ...details.toMap(),
      'email': '',
      'role': UserRole.farmer.name,
      'status': AccountStatus.active.name,
      'facilitatorId': mine['createdBy'],
      'consent': true,
      ...mine,
    });
    _log(batch, 'Farmer registered by facilitator', details.name);
    return finishWrite(batch.commit());
  }

  @override
  Future<void> setAdvisor(String farmerId, String advisorId) {
    final db = FirebaseFirestore.instance;
    return db.runTransaction<void>((transaction) async {
      final farmer = await transaction.get(_users.doc(farmerId));
      if (!farmer.exists || farmer.data()?['role'] != 'farmer' ||
          farmer.data()?['status'] != 'active') {
        throw StateError('Farmer account unavailable');
      }
      if (advisorId.isNotEmpty) {
        final entry = await transaction.get(db.collection('advisors').doc(advisorId));
        if (!entry.exists) throw StateError('Advisor no longer available');
      }
      transaction.update(farmer.reference,
        {'advisorId': advisorId, ...stamps(isNew: false)});
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> assignFacilitator(String farmerId, String facilitatorId) {
    final db = FirebaseFirestore.instance;
    final log = db.collection('activity_logs').doc();
    return db.runTransaction<void>((transaction) async {
      final farmer = await transaction.get(_users.doc(farmerId));
      if (!farmer.exists || farmer.data()?['role'] != 'farmer') {
        throw StateError('Farmer unavailable');
      }
      if (facilitatorId.isNotEmpty) {
        final staff = await transaction.get(_users.doc(facilitatorId));
        if (staff.data()?['role'] != 'facilitator' || staff.data()?['status'] != 'active') {
          throw StateError('Facilitator unavailable');
        }
      }
      transaction.update(farmer.reference,
          {'facilitatorId': facilitatorId, ...stamps(isNew: false)});
      transaction.set(log, {'title': 'Facilitator assigned', 'detail': farmerId,
          'tag': '', ...stamps(isNew: true)});
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> setAccountStatus(UserModel user, AccountStatus status) =>
      _changeAccess(user.uid, status: status);

  @override
  Future<void> setRole(UserModel user, UserRole role) =>
      _changeAccess(user.uid, role: role);

  /// Account status, directory and log commit together on the server. Never
  /// treat a queued/offline or rejected administrative write as approved.
  Future<void> _changeAccess(String uid, {UserRole? role, AccountStatus? status}) {
    final db = FirebaseFirestore.instance;
    final log = db.collection('activity_logs').doc();
    return db.runTransaction<void>((transaction) async {
      final profile = await transaction.get(_users.doc(uid));
      if (!profile.exists) throw StateError('Account unavailable');
      final current = UserModel.fromMap(uid, profile.data()!);
      final nextRole = role ?? current.role;
      final nextStatus = status ?? current.status;
      final entry = db.collection('advisors').doc(uid);
      transaction.update(profile.reference, {
        if (role != null) 'role': nextRole.name,
        if (status != null) 'status': nextStatus.name,
        ...stamps(isNew: false),
      });
      if (nextRole == UserRole.advisor && nextStatus == AccountStatus.active) {
        transaction.set(entry, {'name': current.name, 'district': current.district});
      } else {
        transaction.delete(entry);
      }
      transaction.set(log, {
        'title': role != null ? 'Role changed to ${nextRole.name}' : 'Account ${nextStatus.name}',
        'detail': current.name, 'tag': '', ...stamps(isNew: true),
      });
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> adminUpdate(String uid, Map<String, dynamic> details) {
    final db = FirebaseFirestore.instance;
    return db.runTransaction<void>((transaction) async {
      final profile = await transaction.get(_users.doc(uid));
      if (!profile.exists) throw StateError('Account unavailable');
      transaction.update(profile.reference, {...details, ...stamps(isNew: false)});
      if (profile.data()?['role'] == 'advisor' && profile.data()?['status'] == 'active') {
        transaction.set(db.collection('advisors').doc(uid), {
          'name': details['name'] ?? profile.data()?['name'],
          'district': details['district'] ?? profile.data()?['district'],
        });
      }
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> deleteUserData(String uid) async {
    final db = FirebaseFirestore.instance;
    const owned = {
      'irrigation_records': 'userId',
      'irrigation_schedules': 'userId',
      'crops': 'userId',
      'farms': 'userId',
      'advisor_responses': 'farmerId',
      'advisor_requests': 'farmerId',
    };
    // One at a time: rules may need the profile, so it is deleted last.
    for (final entry in owned.entries) {
      final found = await db
          .collection(entry.key)
          .where(entry.value, isEqualTo: uid)
          .get();
      for (final doc in found.docs) {
        await doc.reference.delete();
      }
    }
    await db.collection('advisors').doc(uid).delete();
    await _users.doc(uid).delete();
  }
}
