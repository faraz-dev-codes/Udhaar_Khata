
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';

import 'package:udhaar_khata/features/reports/data/repositories/customer_statement_repository_impl.dart';

import 'package:udhaar_khata/features/reports/domain/entities/customer_statement.dart';

import 'package:udhaar_khata/features/reports/domain/repositories/customer_statement_repository.dart';

final customerStatementRepositoryProvider =
Provider<CustomerStatementRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return CustomerStatementRepositoryImpl(
    database: database,
  );
});

typedef CustomerStatementParams = ({
String customerId,
String ownerUid,
DateTime startDate,
DateTime endDate,
});

final customerStatementProvider =
FutureProvider.autoDispose.family<
    CustomerStatement,
    CustomerStatementParams>(
      (ref, params) {
    final repository = ref.watch(
      customerStatementRepositoryProvider,
    );

    return repository.getCustomerStatement(
      customerId: params.customerId,
      ownerUid: params.ownerUid,
      startDate: params.startDate,
      endDate: params.endDate,
    );
  },
);
