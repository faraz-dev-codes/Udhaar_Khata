
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';

typedef CustomerLedgerParams = ({
String customerId,
String ownerUid,
});

final customerTransactionsProvider =
StreamProvider.family<List<LedgerTransaction>, CustomerLedgerParams>(
      (ref, params) {
    final repository = ref.watch(ledgerRepositoryProvider);

    return repository.watchCustomerTransactions(
      params.customerId,
      params.ownerUid,
    );
  },
);

final customerBalanceProvider =
FutureProvider.family<int, CustomerLedgerParams>(
      (ref, params) {
    final repository = ref.watch(ledgerRepositoryProvider);

    return repository.getCustomerNetBalance(
      params.customerId,
      params.ownerUid,
    );
  },
);
