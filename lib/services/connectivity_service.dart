import 'package:connectivity_plus/connectivity_plus.dart';

/// Reports whether the device has a network connection.
/// Note: a connection (e.g. Wi-Fi) does not guarantee that the internet works,
/// so the Phase 6 sync service must still handle failed uploads.
abstract class ConnectivityService {
  Future<bool> isConnected();
  Stream<bool> get changes;
}

class ConnectivityServiceImpl implements ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  @override
  Future<bool> isConnected() async =>
      _hasNetwork(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get changes =>
      _connectivity.onConnectivityChanged.map(_hasNetwork);
}
