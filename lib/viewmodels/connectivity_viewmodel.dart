import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

/// Exposes the online/offline state to the UI.
class ConnectivityViewModel extends ChangeNotifier {
  ConnectivityViewModel(this._service) {
    _subscription = _service.changes.listen(_update);
    _service.isConnected().then(_update);
  }

  final ConnectivityService _service;
  late final StreamSubscription<bool> _subscription;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  void _update(bool online) {
    if (online == _isOnline) return;
    _isOnline = online;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
