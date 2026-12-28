
import '../entities/ledger_transaction.dart';

abstract class LedgerRepository {
  Future<void> addTransaction(LedgerTransaction transaction);

  Future<List<LedgerTransaction>> getCustomerTransactions(
      String customerId,
      String ownerUid,
      );

  Stream<List<LedgerTransaction>> watchCustomerTransactions(
      String customerId,
      String ownerUid,
      );

  Future<int> getCustomerNetBalance(
      String customerId,
      String ownerUid,
      );
}

