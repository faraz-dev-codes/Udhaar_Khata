
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity;

  ConnectivityService({
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  /// Checks whether any network connection is available.
  Future<bool> hasNetworkConnection() async {
    final results = await _connectivity.checkConnectivity();

    return results.any(
          (result) => result != ConnectivityResult.none,
    );
  }

  /// Listens for network connection changes.
  Stream<bool> get connectionStatusStream {
    return _connectivity.onConnectivityChanged.map(
          (results) => results.any(
            (result) => result != ConnectivityResult.none,
      ),
    );
  }
}

