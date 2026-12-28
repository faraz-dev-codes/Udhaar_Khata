
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/ledger/data/repositories/correction_repository_impl.dart';
import 'package:udhaar_khata/features/ledger/domain/repositories/correction_repository.dart';

final correctionRepositoryProvider =
Provider<CorrectionRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return CorrectionRepositoryImpl(
    database: database,
  );
});

