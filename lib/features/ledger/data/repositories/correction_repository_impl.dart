

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:udhaar_khata/core/database/app_database.dart'
    hide Customer, LedgerTransaction;
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_correction.dart';
import 'package:udhaar_khata/features/ledger/domain/repositories/correction_repository.dart';

class CorrectionRepositoryImpl implements CorrectionRepository {
  final AppDatabase database;

  CorrectionRepositoryImpl({
    required this.database,
  });

  @override
  Future<void> correctTransaction({
    required String transactionId,
    required String ownerUid,
    required int newAmountPaisa,
    required String reason,
    required String correctedBy,
  }) async {
    if (newAmountPaisa <= 0) {
      throw ArgumentError('New amount must be greater than zero.');
    }

    if (reason.trim().isEmpty) {
      throw ArgumentError('Correction reason is required.');
    }

    await database.transaction(() async {
      // Find the transaction and verify ownership.
      final existingTransaction =
      await (database.select(database.ledgerTransactions)
        ..where((t) =>
        t.id.equals(transactionId) &
        t.ownerUid.equals(ownerUid)))
          .getSingleOrNull();

      if (existingTransaction == null) {
        throw StateError('Transaction not found.');
      }

      final oldAmountPaisa = existingTransaction.amountPaisa;
      final correctionId = const Uuid().v4();
      final now = DateTime.now();

      // Save the correction history.
      await database.into(database.corrections).insert(
        CorrectionsCompanion.insert(
          id: correctionId,
          transactionId: transactionId,
          oldAmountPaisa: oldAmountPaisa,
          newAmountPaisa: newAmountPaisa,
          reason: reason.trim(),
          correctedAt: now,
          correctedBy: correctedBy,
          syncStatus: const Value('PENDING_SYNC'),
        ),
      );

      // Update the current transaction amount.
      await (database.update(database.ledgerTransactions)
        ..where((t) =>
        t.id.equals(transactionId) &
        t.ownerUid.equals(ownerUid)))
          .write(
        LedgerTransactionsCompanion(
          amountPaisa: Value(newAmountPaisa),
          syncStatus: const Value('PENDING_SYNC'),
        ),
      );

      // Add correction to the sync queue.
      await database.into(database.syncQueue).insert(
        SyncQueueCompanion.insert(
          id: '${correctionId}_sync',
          entityType: 'CORRECTION',
          entityId: correctionId,
          operation: 'CREATE',
          payloadJson: jsonEncode({
            'id': correctionId,
            'transactionId': transactionId,
            'ownerUid': ownerUid,
            'oldAmountPaisa': oldAmountPaisa,
            'newAmountPaisa': newAmountPaisa,
            'reason': reason.trim(),
            'correctedAt': now.toIso8601String(),
            'correctedBy': correctedBy,
          }),
          createdAt: now,
        ),
      );
    });
  }

  @override
  Future<List<LedgerCorrection>> getCorrections(
      String transactionId,
      String ownerUid,
      ) async {
    // Verify ownership before returning correction history.
    final transaction =
    await (database.select(database.ledgerTransactions)
      ..where((t) =>
      t.id.equals(transactionId) &
      t.ownerUid.equals(ownerUid)))
        .getSingleOrNull();

    if (transaction == null) {
      return [];
    }

    final query = database.select(database.corrections)
      ..where((c) => c.transactionId.equals(transactionId))
      ..orderBy([
            (c) => OrderingTerm.desc(c.correctedAt),
      ]);

    final rows = await query.get();

    return rows.map((row) {
      return LedgerCorrection(
        id: row.id,
        transactionId: row.transactionId,
        oldAmountPaisa: row.oldAmountPaisa,
        newAmountPaisa: row.newAmountPaisa,
        reason: row.reason,
        correctedAt: row.correctedAt,
        correctedBy: row.correctedBy,
        syncStatus: row.syncStatus,
      );
    }).toList();
  }
}
