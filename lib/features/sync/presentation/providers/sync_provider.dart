
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/app_database.dart';
import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/sync/data/services/sync_service.dart';

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    database: ref.watch(appDatabaseProvider),
    firestore: FirebaseFirestore.instance,
  );
});

final pendingSyncJobsProvider =
StreamProvider<List<SyncQueueData>>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return (database.select(database.syncQueue)
    ..where((job) => job.status.equals('PENDING')))
      .watch();
});
