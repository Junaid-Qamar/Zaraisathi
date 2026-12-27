import 'package:flutter/foundation.dart';

import '../services/firebase/firebase_service.dart';

enum StartupStatus { loading, ready, failed }

/// Tracks Firebase initialization for the splash screen and router.
class AppStartupViewModel extends ChangeNotifier {
  AppStartupViewModel(this._firebaseService);

  final FirebaseService _firebaseService;

  StartupStatus _status = StartupStatus.loading;
  StartupStatus get status => _status;
  bool get isReady => _status == StartupStatus.ready;

  Future<void> start() async {
    _setStatus(StartupStatus.loading);
    try {
      await _firebaseService.initialize();
      _setStatus(StartupStatus.ready);
    } catch (error) {
      debugPrint('Startup failed: $error');
      _setStatus(StartupStatus.failed);
    }
  }

  void _setStatus(StartupStatus value) {
    _status = value;
    notifyListeners();
  }
}
