
import 'package:drift/drift.dart';

import 'package:udhaar_khata/core/database/app_database.dart'
    hide Customer, LedgerTransaction;

import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_correction.dart';

import 'package:udhaar_khata/features/reports/domain/entities/customer_statement.dart';
import 'package:udhaar_khata/features/reports/domain/repositories/customer_statement_repository.dart';

class CustomerStatementRepositoryImpl
    implements CustomerStatementRepository {
  final AppDatabase database;

  CustomerStatementRepositoryImpl({
    required this.database,
  });

  @override
  Future<CustomerStatement> getCustomerStatement({
    required String customerId,
    required String ownerUid,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final endExclusive = DateTime(
      endDate.year,
      endDate.month,
      endDate.day + 1,
    );

    if (!endExclusive.isAfter(start)) {
      throw ArgumentError(
        'End date must not be before start date.',
      );
    }

    // 1. Get transactions before the selected period.
    final openingQuery = database.select(
      database.ledgerTransactions,
    )..where(
          (t) =>
      t.customerId.equals(customerId) &
      t.ownerUid.equals(ownerUid) &
      t.occurredAt.isSmallerThanValue(start),
    );

    final openingTransactions = await openingQuery.get();

    int openingBalance = 0;

    for (final transaction in openingTransactions) {
      if (transaction.type ==
          TransactionType.creditGiven.name) {
        openingBalance += transaction.amountPaisa;
      } else if (transaction.type ==
          TransactionType.paymentReceived.name) {
        openingBalance -= transaction.amountPaisa;
      }
    }

    // 2. Get transactions inside the selected period.
    final periodQuery = database.select(
      database.ledgerTransactions,
    )..where(
          (t) =>
      t.customerId.equals(customerId) &
      t.ownerUid.equals(ownerUid) &
      t.occurredAt.isBiggerOrEqualValue(start) &
      t.occurredAt.isSmallerThanValue(endExclusive),
    );

    periodQuery.orderBy([
          (t) => OrderingTerm.asc(t.occurredAt),
    ]);

    final periodRows = await periodQuery.get();

    int totalCredit = 0;
    int totalPayments = 0;

    final transactions = periodRows.map((row) {
      final entity = _toTransaction(row);

      if (entity.type == TransactionType.creditGiven) {
        totalCredit += entity.amountPaisa;
      } else {
        totalPayments += entity.amountPaisa;
      }

      return entity;
    }).toList();

    // 3. Retrieve correction history for transactions
    // included in this statement period.
    final transactionIds =
    periodRows.map((row) => row.id).toList();

    final List<LedgerCorrection> corrections = [];

    if (transactionIds.isNotEmpty) {
      final correctionQuery = database.select(
        database.corrections,
      )..where(
            (c) => c.transactionId.isIn(transactionIds),
      );

      correctionQuery.orderBy([
            (c) => OrderingTerm.asc(c.correctedAt),
      ]);

      final correctionRows = await correctionQuery.get();

      for (final row in correctionRows) {
        corrections.add(
          LedgerCorrection(
            id: row.id,
            transactionId: row.transactionId,
            oldAmountPaisa: row.oldAmountPaisa,
            newAmountPaisa: row.newAmountPaisa,
            reason: row.reason,
            correctedAt: row.correctedAt,
            correctedBy: row.correctedBy,
            syncStatus: row.syncStatus,
          ),
        );
      }
    }

    return CustomerStatement(
      openingBalancePaisa: openingBalance,
      totalCreditPaisa: totalCredit,
      totalPaymentsPaisa: totalPayments,
      transactions: transactions,
      corrections: corrections,
    );
  }

  LedgerTransaction _toTransaction(dynamic row) {
    return LedgerTransaction(
      id: row.id,
      ownerUid: row.ownerUid,
      customerId: row.customerId,
      type: TransactionType.values.firstWhere(
            (type) => type.name == row.type,
      ),
      amountPaisa: row.amountPaisa,
      description: row.description,
      occurredAt: row.occurredAt,
      createdAt: row.createdAt,
      createdBy: row.createdBy,
      syncStatus: row.syncStatus,
    );
  }
}
