import 'dart:typed_data';
import '../core/models.dart';

abstract class Backend {
  bool get demo;
  String? get currentEmail;
  Stream<String?> get session;
  Stream<Profile?> profile(String uid);
  Future<void> login(String email, String password);
  Future<void> register(
    String email,
    String password,
    String name,
    String district,
    String phone,
    Role requestedRole,
  );
  Future<void> completeProfile(
    String name,
    String district,
    String phone,
    Role role,
  );
  Future<void> resetPassword(String email);
  Future<void> logout();
  Future<void> updateProfile(
    Profile profile,
    String name,
    String district,
    String phone,
  );
  Stream<SnapshotData<Entry>> records(String owner, RecordKind kind);
  Future<void> saveRecord(
    String owner,
    RecordKind kind,
    Map<String, dynamic> data, {
    String? id,
  });
  Future<void> deleteRecord(String owner, RecordKind kind, String id);
  Future<String> uploadPhoto(String owner, Uint8List data, String mimeType);
  Future<Uint8List?> loadPhoto(String path);
  Stream<SnapshotData<Profile>> users({String? facilitatorId});
  Stream<SnapshotData<Entry>> advisors();
  Future<void> setRole(Profile target, Role role, String requestStatus);
  Future<void> assignFacilitator(Profile farmer, String facilitatorId);
  Stream<SnapshotData<Entry>> consultations(Profile user);
  Future<void> createConsultation(
    Profile user,
    String advisorId,
    String advisorName,
    String subject,
    String message,
  );
  Stream<SnapshotData<Entry>> messages(String consultationId);
  Future<void> sendMessage(Profile user, String consultationId, String text);
  Future<void> resolveConsultation(String consultationId);
}

String friendlyError(Object error) {
  final s = error.toString();
  if (s.contains('invalid-credential') ||
      s.contains('wrong-password') ||
      s.contains('user-not-found')) {
    return 'Email or password is incorrect.';
  }
  if (s.contains('email-already-in-use')) {
    return 'An account with this email already exists.';
  }
  if (s.contains('weak-password')) {
    return 'Choose a stronger password (at least 8 characters).';
  }
  if (s.contains('permission-denied') || s.contains('unauthorized')) {
    return 'You do not have permission for this action.';
  }
  if (s.contains('network-request-failed') || s.contains('unavailable')) {
    return 'Connection unavailable. Please try again when online.';
  }
  if (s.contains('too-many-requests')) {
    return 'Too many attempts. Please wait and retry.';
  }
  if (s.startsWith('Bad state:')) return s.replaceFirst('Bad state: ', '');
  return 'Something went wrong. Please try again.';
}
