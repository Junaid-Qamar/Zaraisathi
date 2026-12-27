import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';

/// Where the current person stands. The router decides screens from this.
enum SessionStatus {
  unknown,
  signedOut,
  unverified,
  loadingProfile,
  needsProfile,
  pending,
  suspended,
  active,
}

/// Holds the login session and performs account actions.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._auth, this._users);

  final AuthRepository _auth;
  final UserRepository _users;

  StreamSubscription<AuthUser?>? _authSubscription;
  StreamSubscription<UserModel?>? _profileSubscription;

  bool _authKnown = false;
  bool _profileLoaded = false;
  AuthUser? _user;
  UserModel? _profile;
  bool _isBusy = false;
  AuthFailure? _failure;

  AuthUser? get user => _user;
  UserModel? get profile => _profile;
  bool get isBusy => _isBusy;
  AuthFailure? get failure => _failure;

  SessionStatus get status {
    if (!_authKnown) return SessionStatus.unknown;
    final user = _user;
    if (user == null) return SessionStatus.signedOut;
    if (!user.emailVerified) return SessionStatus.unverified;
    if (!_profileLoaded) return SessionStatus.loadingProfile;
    final profile = _profile;
    if (profile == null) return SessionStatus.needsProfile;
    return switch (profile.status) {
      AccountStatus.active => SessionStatus.active,
      AccountStatus.pending => SessionStatus.pending,
      AccountStatus.suspended => SessionStatus.suspended,
    };
  }

  /// Call once, after Firebase is ready.
  void start() {
    _authSubscription ??= _auth.userChanges.listen(_onUserChanged);
  }

  void _onUserChanged(AuthUser? user) {
    final accountChanged = user?.uid != _user?.uid;
    _authKnown = true;
    _user = user;
    if (accountChanged) {
      _profileSubscription?.cancel();
      _profile = null;
      _profileLoaded = false;
      if (user != null) {
        _profileSubscription = _users.watchProfile(user.uid).listen(
          (profile) {
            _profile = profile;
            _profileLoaded = true;
            notifyListeners();
          },
          onError: (Object error) => debugPrint('Profile error: $error'),
        );
      }
    }
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => _auth.signIn(email, password));

  Future<bool> register({
    required String email,
    required String password,
    required ProfileDetails details,
    required UserRole role,
  }) =>
      _run(() async {
        // Public sign-up can never create an administrator.
        if (role == UserRole.admin) throw StateError('Not allowed');
        final user = await _auth.register(email, password);
        // If saving fails, the "complete profile" screen recovers later.
        await _users.createProfile(user, details, role);
        await _auth.sendEmailVerification();
      });

  Future<bool> completeProfile(ProfileDetails details, UserRole role) =>
      _run(() => _users.createProfile(_user!, details, role));

  Future<bool> refreshProfile() => _run(() async {
        final uid = _user?.uid;
        if (uid == null) throw StateError('Not signed in');
        final profile = await _users.fetchProfile(uid);
        if (_user?.uid == uid) {
          _profile = profile;
          _profileLoaded = true;
          notifyListeners();
        }
      });

  Future<bool> updateProfile(ProfileDetails details) =>
      _run(() => _users.updateProfile(_user!.uid, details));

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordReset(email));

  Future<bool> resendVerification() => _run(_auth.sendEmailVerification);

  Future<bool> checkVerification() => _run(_auth.reloadUser);

  Future<bool> changePassword(String current, String next) =>
      _run(() => _auth.changePassword(current, next));

  /// Deletes the account and its data. Needs the password again.
  Future<bool> deleteAccount(String password) => _run(() async {
        final uid = _user!.uid;
        await _auth.reauthenticate(password);
        await _users.deleteUserData(uid);
        await _auth.deleteCurrentUser();
      });

  Future<bool> signOut() => _run(_auth.signOut);

  /// Runs an action with a busy flag. Returns false and sets [failure] on error.
  Future<bool> _run(Future<void> Function() action) async {
    if (_isBusy) return false;
    _isBusy = true;
    _failure = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (error) {
      _failure = error.failure;
      return false;
    } catch (error) {
      debugPrint('Account action failed: $error');
      _failure = AuthFailure.unknown;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
