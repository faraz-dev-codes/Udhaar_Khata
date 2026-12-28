
import 'package:drift/drift.dart';

import 'package:udhaar_khata/core/database/app_database.dart'
    hide Customer, LedgerTransaction;

import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';

import 'package:udhaar_khata/features/reports/domain/entities/daily_summary.dart';

import 'package:udhaar_khata/features/reports/domain/repositories/daily_summary_repository.dart';

class DailySummaryRepositoryImpl
    implements DailySummaryRepository {
  final AppDatabase database;

  DailySummaryRepositoryImpl({
    required this.database,
  });

  @override
  Future<DailySummary> getDailySummary({
    required String ownerUid,
    required DateTime date,
  }) async {
    // Start of selected day in local time.
    final startOfDay = DateTime(
      date.year,
      date.month,
      date.day,
    );

    // Start of the following day.
    final endOfDay = DateTime(
      date.year,
      date.month,
      date.day + 1,
    );

    // Retrieve only this shop owner's transactions
    // that occurred during the selected day.
    final query = database.select(
      database.ledgerTransactions,
    )..where(
          (transaction) =>
      transaction.ownerUid.equals(ownerUid) &
      transaction.occurredAt.isBiggerOrEqualValue(
        startOfDay,
      ) &
      transaction.occurredAt.isSmallerThanValue(
        endOfDay,
      ),
    );

    final transactions = await query.get();

    int totalCreditPaisa = 0;
    int totalPaymentsPaisa = 0;

    for (final transaction in transactions) {
      if (transaction.type ==
          TransactionType.creditGiven.name) {
        totalCreditPaisa += transaction.amountPaisa;
      } else if (transaction.type ==
          TransactionType.paymentReceived.name) {
        totalPaymentsPaisa += transaction.amountPaisa;
      }
    }

    return DailySummary(
      totalCreditPaisa: totalCreditPaisa,
      totalPaymentsPaisa: totalPaymentsPaisa,
      totalTransactions: transactions.length,
    );
  }
}
