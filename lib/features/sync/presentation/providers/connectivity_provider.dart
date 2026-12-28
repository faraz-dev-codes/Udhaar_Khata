
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/sync/data/services/connectivity_service.dart';

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

final connectionStatusProvider = StreamProvider<bool>((ref) async* {
  final service = ref.watch(connectivityServiceProvider);

  // Check the current connection first.
  yield await service.hasNetworkConnection();

  // Then listen for future connection changes.
  yield* service.connectionStatusStream;
});
