import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

/// Exposes the online/offline state to the UI.
class ConnectivityViewModel extends ChangeNotifier {
  ConnectivityViewModel(this._service) {
    _subscription = _service.changes.listen(_update, onError: _onError);
    _service.isConnected().then(_update, onError: _onError);
  }

  final ConnectivityService _service;
  late final StreamSubscription<bool> _subscription;

  bool _disposed = false;
  bool _isOnline = true;
  bool get isOnline => _isOnline;

  void _update(bool online) {
    if (_disposed || online == _isOnline) return;
    _isOnline = online;
    notifyListeners();
  }

  void _onError(Object error) {
    // A platform connectivity probe can fail; do not crash the app or claim
    // the network is offline without evidence. Requests handle their errors.
    debugPrint('Connectivity check failed: $error');
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
