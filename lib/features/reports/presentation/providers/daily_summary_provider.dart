
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';

import 'package:udhaar_khata/features/reports/data/repositories/daily_summary_repository_impl.dart';

import 'package:udhaar_khata/features/reports/domain/entities/daily_summary.dart';

import 'package:udhaar_khata/features/reports/domain/repositories/daily_summary_repository.dart';

final dailySummaryRepositoryProvider =
Provider<DailySummaryRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return DailySummaryRepositoryImpl(
    database: database,
  );
});

typedef DailySummaryParams = ({
String ownerUid,
DateTime date,
});

final dailySummaryProvider =
FutureProvider.family<DailySummary, DailySummaryParams>(
      (ref, params) {
    final repository = ref.watch(
      dailySummaryRepositoryProvider,
    );

    return repository.getDailySummary(
      ownerUid: params.ownerUid,
      date: params.date,
    );
  },
);
