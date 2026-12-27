import 'package:flutter/foundation.dart';

import '../services/synchronization/sync_service.dart';
import 'connectivity_viewmodel.dart';

enum SyncStatus { synced, syncing, waiting }

/// Sync state for the app bar. Syncs again when the network returns.
class SyncViewModel extends ChangeNotifier {
  SyncViewModel(this._service, this._connectivity) {
    _connectivity.addListener(_onConnectivity);
  }

  final SyncService _service;
  final ConnectivityViewModel _connectivity;

  bool _disposed = false;
  SyncStatus _status = SyncStatus.synced;
  SyncStatus get status =>
      _connectivity.isOnline ? _status : SyncStatus.waiting;

  void _onConnectivity() {
    if (_connectivity.isOnline) {
      sync();
    } else {
      notifyListeners();
    }
  }

  Future<void> sync() async {
    if (_disposed || !_connectivity.isOnline || _status == SyncStatus.syncing) return;
    _status = SyncStatus.syncing;
    notifyListeners();
    try {
      final done = await _service.waitForUpload();
      _status = done ? SyncStatus.synced : SyncStatus.waiting;
    } catch (_) {
      _status = SyncStatus.waiting;
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivity.removeListener(_onConnectivity);
    super.dispose();
  }
}
