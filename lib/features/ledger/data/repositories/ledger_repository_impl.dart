
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:udhaar_khata/core/database/app_database.dart'
    hide Customer, LedgerTransaction;
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:udhaar_khata/features/ledger/domain/repositories/ledger_repository.dart';

class LedgerRepositoryImpl implements LedgerRepository {
  final AppDatabase database;

  LedgerRepositoryImpl({
    required this.database,
  });

  @override
  Future<void> addTransaction(LedgerTransaction transaction) async {
    if (transaction.amountPaisa <= 0) {
      throw ArgumentError('Transaction amount must be greater than zero.');
    }

    await database.transaction(() async {
      // Verify that the customer belongs to this shopkeeper.
      final customer = await (database.select(database.customers)
        ..where((c) =>
        c.id.equals(transaction.customerId) &
        c.ownerUid.equals(transaction.ownerUid) &
        c.isDeleted.equals(false)))
          .getSingleOrNull();

      if (customer == null) {
        throw StateError('Customer not found.');
      }

      final now = DateTime.now();

      await database.into(database.ledgerTransactions).insert(
        LedgerTransactionsCompanion.insert(
          id: transaction.id,
          ownerUid: transaction.ownerUid,
          customerId: transaction.customerId,
          type: transaction.type.name,
          amountPaisa: transaction.amountPaisa,
          description: Value(transaction.description),
          occurredAt: transaction.occurredAt,
          createdAt: transaction.createdAt,
          createdBy: transaction.createdBy,
          syncStatus: const Value('PENDING_SYNC'),
        ),
      );

      await database.into(database.syncQueue).insert(
        SyncQueueCompanion.insert(
          id: '${transaction.id}_sync',
          entityType: 'TRANSACTION',
          entityId: transaction.id,
          operation: 'CREATE',
          payloadJson: jsonEncode({
            'id': transaction.id,
            'ownerUid': transaction.ownerUid,
            'customerId': transaction.customerId,
            'type': transaction.type.name,
            'amountPaisa': transaction.amountPaisa,
            'description': transaction.description,
            'occurredAt': transaction.occurredAt.toIso8601String(),
            'createdAt': transaction.createdAt.toIso8601String(),
            'createdBy': transaction.createdBy,
          }),
          createdAt: now,
        ),
      );
    });
  }

  @override
  Future<List<LedgerTransaction>> getCustomerTransactions(
      String customerId,
      String ownerUid,
      ) async {
    final query = database.select(database.ledgerTransactions)
      ..where((t) =>
      t.customerId.equals(customerId) &
      t.ownerUid.equals(ownerUid))
      ..orderBy([
            (t) => OrderingTerm.desc(t.occurredAt),
      ]);

    final rows = await query.get();
    return rows.map(_toEntity).toList();
  }

  @override
  Stream<List<LedgerTransaction>> watchCustomerTransactions(
      String customerId,
      String ownerUid,
      ) {
    final query = database.select(database.ledgerTransactions)
      ..where((t) =>
      t.customerId.equals(customerId) &
      t.ownerUid.equals(ownerUid))
      ..orderBy([
            (t) => OrderingTerm.desc(t.occurredAt),
      ]);

    return query.watch().map(
          (rows) => rows.map(_toEntity).toList(),
    );
  }

  @override
  Future<int> getCustomerNetBalance(
      String customerId,
      String ownerUid,
      ) async {
    final transactions = await getCustomerTransactions(
      customerId,
      ownerUid,
    );

    int balance = 0;

    for (final transaction in transactions) {
      if (transaction.type == TransactionType.creditGiven) {
        balance += transaction.amountPaisa;
      } else {
        balance -= transaction.amountPaisa;
      }
    }

    return balance;
  }

  LedgerTransaction _toEntity(dynamic row) {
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
