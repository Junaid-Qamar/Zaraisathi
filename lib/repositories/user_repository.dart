import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';
import 'firestore_write.dart';
import 'stamps.dart';

abstract class UserRepository {
  /// Emits the profile, or null when the server confirms there is none.
  Stream<UserModel?> watchProfile(String uid);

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
  Future<void> setAdvisor(String farmerId, String advisorId) =>
      finishWrite(_users
          .doc(farmerId)
          .update({'advisorId': advisorId, ...stamps(isNew: false)}));

  @override
  Future<void> assignFacilitator(String farmerId, String facilitatorId) {
    final batch = FirebaseFirestore.instance.batch();
    batch.update(_users.doc(farmerId),
        {'facilitatorId': facilitatorId, ...stamps(isNew: false)});
    _log(batch, 'Facilitator assigned', farmerId);
    return finishWrite(batch.commit());
  }

  @override
  Future<void> setAccountStatus(UserModel user, AccountStatus status) {
    final batch = FirebaseFirestore.instance.batch();
    batch.update(_users.doc(user.uid),
        {'status': status.name, ...stamps(isNew: false)});
    // Only active advisors appear in the public directory.
    if (user.role == UserRole.advisor) {
      final entry =
          FirebaseFirestore.instance.collection('advisors').doc(user.uid);
      if (status == AccountStatus.active) {
        batch.set(entry, {'name': user.name, 'district': user.district});
      } else {
        batch.delete(entry);
      }
    }
    _log(batch, 'Account ${status.name}', user.name);
    return finishWrite(batch.commit());
  }

  @override
  Future<void> adminUpdate(String uid, Map<String, dynamic> details) =>
      finishWrite(
          _users.doc(uid).update({...details, ...stamps(isNew: false)}));

  @override
  Future<void> setRole(UserModel user, UserRole role) {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    batch.update(
        _users.doc(user.uid), {'role': role.name, ...stamps(isNew: false)});
    final entry = db.collection('advisors').doc(user.uid);
    if (role == UserRole.advisor && user.status == AccountStatus.active) {
      batch.set(entry, {'name': user.name, 'district': user.district});
    } else {
      batch.delete(entry);
    }
    _log(batch, 'Role changed to ${role.name}', user.name);
    return finishWrite(batch.commit());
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
