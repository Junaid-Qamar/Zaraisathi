import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

/// Reasons an authentication action can fail, independent of Firebase.
enum AuthFailure {
  invalidCredentials,
  emailInUse,
  invalidEmail,
  weakPassword,
  userDisabled,
  tooManyRequests,
  network,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure);
  final AuthFailure failure;
}

abstract class AuthRepository {
  Stream<AuthUser?> get userChanges;
  Future<AuthUser> register(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();
  Future<void> reloadUser();
  Future<void> changePassword(String currentPassword, String newPassword);
  Future<void> reauthenticate(String password);
  Future<void> deleteCurrentUser();
}

class FirebaseAuthRepository implements AuthRepository {
  // A getter, so nothing touches Firebase before it is initialized.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  AuthUser _toAuthUser(User user) => AuthUser(
        uid: user.uid,
        email: user.email ?? '',
        emailVerified: user.emailVerified,
      );

  @override
  Stream<AuthUser?> get userChanges => _auth
      .userChanges()
      .map((user) => user == null ? null : _toAuthUser(user));

  @override
  Future<AuthUser> register(String email, String password) => _guard(() async {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return _toAuthUser(result.user!);
      });

  @override
  Future<void> signIn(String email, String password) => _guard(() async {
        await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> sendPasswordReset(String email) => _guard(
        () => _auth.sendPasswordResetEmail(email: email.trim()),
      );

  @override
  Future<void> sendEmailVerification() => _guard(() async {
        await _auth.currentUser?.sendEmailVerification();
      });

  @override
  Future<void> reloadUser() => _guard(() async {
        await _auth.currentUser?.reload();
        // A new token is needed so security rules see "email_verified".
        await _auth.currentUser?.getIdToken(true);
      });

  @override
  Future<void> changePassword(String currentPassword, String newPassword) =>
      _guard(() async {
        final user = _auth.currentUser!;
        // Firebase requires a recent login before changing the password.
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: user.email!,
            password: currentPassword,
          ),
        );
        await user.updatePassword(newPassword);
      });

  @override
  Future<void> reauthenticate(String password) => _guard(() async {
        final user = _auth.currentUser!;
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: user.email!, password: password),
        );
      });

  @override
  Future<void> deleteCurrentUser() =>
      _guard(() async => _auth.currentUser?.delete());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw AuthException(switch (error.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          AuthFailure.invalidCredentials,
        'email-already-in-use' => AuthFailure.emailInUse,
        'invalid-email' => AuthFailure.invalidEmail,
        'weak-password' => AuthFailure.weakPassword,
        'user-disabled' => AuthFailure.userDisabled,
        'too-many-requests' => AuthFailure.tooManyRequests,
        'network-request-failed' => AuthFailure.network,
        _ => AuthFailure.unknown,
      });
    }
  }
}
