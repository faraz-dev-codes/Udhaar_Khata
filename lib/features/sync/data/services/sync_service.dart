
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';

import 'package:udhaar_khata/core/database/app_database.dart';

class SyncService {
  final AppDatabase database;
  final FirebaseFirestore firestore;

  bool _isSyncing = false;

  SyncService({
    required this.database,
    required this.firestore,
  });

  Future<void> syncPendingJobs(String ownerUid) async {
    if (_isSyncing) return;

    _isSyncing = true;

    try {
      final jobs = await (database.select(database.syncQueue)
        ..where((job) => job.status.isIn(['PENDING', 'FAILED']))
        ..orderBy([
              (job) => OrderingTerm.asc(job.createdAt),
        ]))
          .get();

      final ownerJobs = jobs.where((job) {
        try {
          final payload = _decodePayload(job.payloadJson);
          return payload['ownerUid'] == ownerUid;
        } catch (_) {
          return false;
        }
      }).toList();

      const priority = {
        'CUSTOMER': 0,
        'TRANSACTION': 1,
        'CORRECTION': 2,
      };

      ownerJobs.sort((a, b) {
        final priorityComparison =
        (priority[a.entityType] ?? 99)
            .compareTo(priority[b.entityType] ?? 99);

        if (priorityComparison != 0) {
          return priorityComparison;
        }

        final dateComparison = a.createdAt.compareTo(b.createdAt);

        if (dateComparison != 0) {
          return dateComparison;
        }

        return a.id.compareTo(b.id);
      });

      final blockedTransactionIds = <String>{};

      for (final job in ownerJobs) {
        final payload = _decodePayload(job.payloadJson);

        if (job.entityType == 'CORRECTION') {
          final transactionId = payload['transactionId'] as String?;

          if (transactionId == null ||
              blockedTransactionIds.contains(transactionId)) {
            continue;
          }
        }

        try {
          await _uploadJob(job, ownerUid);
          await _markJobSynced(job);
        } catch (error) {
          await _markJobFailed(job, error);

          if (job.entityType == 'TRANSACTION') {
            blockedTransactionIds.add(job.entityId);
          }

          if (job.entityType == 'CORRECTION') {
            final transactionId = payload['transactionId'] as String?;

            if (transactionId != null) {
              blockedTransactionIds.add(transactionId);
            }
          }

          print('Sync failed for ${job.entityType}: $error');
        }
      }
    } finally {
      try {
        await _refreshLocalSyncStatuses(ownerUid);
      } finally {
        _isSyncing = false;
      }
    }
  }

  Map<String, dynamic> _decodePayload(String payloadJson) {
    return jsonDecode(payloadJson) as Map<String, dynamic>;
  }

  // Convert Dart enum names and already-uppercase values
  // into the exact values accepted by Firestore rules.
  String _firestoreTransactionType(dynamic value) {
    switch (value) {
      case 'creditGiven':
      case 'CREDIT_GIVEN':
        return 'CREDIT_GIVEN';

      case 'paymentReceived':
      case 'PAYMENT_RECEIVED':
        return 'PAYMENT_RECEIVED';

      default:
        throw ArgumentError(
          'Invalid transaction type: $value',
        );
    }
  }

  Future<void> _uploadJob(
      SyncQueueData job,
      String ownerUid,
      ) async {
    final payload = _decodePayload(job.payloadJson);

    if (payload['ownerUid'] != ownerUid) {
      throw StateError('Sync owner mismatch.');
    }

    final userRef = firestore.collection('users').doc(ownerUid);

    switch (job.entityType) {
      case 'CUSTOMER':
        final customerRef =
        userRef.collection('customers').doc(job.entityId);

        await customerRef.set(
          {
            ...payload,
            'createdAt': DateTime.parse(
              payload['createdAt'] as String,
            ),
            'updatedAt': DateTime.parse(
              payload['updatedAt'] as String,
            ),
          },
          SetOptions(merge: true),
        );
        break;

      case 'TRANSACTION':
        final customerId = payload['customerId'] as String;

        final customerSnapshot = await userRef
            .collection('customers')
            .doc(customerId)
            .get();

        if (!customerSnapshot.exists) {
          throw StateError(
            'Customer $customerId is not synced yet.',
          );
        }

        final transactionRef =
        userRef.collection('transactions').doc(job.entityId);

        await transactionRef.set(
          {
            ...payload,
            'type': _firestoreTransactionType(payload['type']),
            'occurredAt': DateTime.parse(
              payload['occurredAt'] as String,
            ),
            'createdAt': DateTime.parse(
              payload['createdAt'] as String,
            ),
          },
          SetOptions(merge: true),
        );
        break;

      case 'CORRECTION':
        final transactionId =
        payload['transactionId'] as String;

        final transactionRef =
        userRef.collection('transactions').doc(transactionId);

        final transactionSnapshot = await transactionRef.get();

        if (!transactionSnapshot.exists) {
          throw StateError(
            'Transaction $transactionId is not synced yet.',
          );
        }

        final correctionRef =
        userRef.collection('corrections').doc(job.entityId);

        final batch = firestore.batch();

        batch.set(
          correctionRef,
          {
            ...payload,
            'correctedAt': DateTime.parse(
              payload['correctedAt'] as String,
            ),
          },
          SetOptions(merge: true),
        );

        batch.set(
          transactionRef,
          {
            'amountPaisa': payload['newAmountPaisa'],
            'lastCorrectionId': job.entityId,
          },
          SetOptions(merge: true),
        );

        await batch.commit();
        break;

      default:
        throw UnsupportedError(
          'Unknown sync entity: ${job.entityType}',
        );
    }
  }

  Future<void> _markJobSynced(SyncQueueData job) async {
    final now = DateTime.now();

    await database.transaction(() async {
      await database.into(database.syncReceipts).insertOnConflictUpdate(
        SyncReceiptsCompanion.insert(
          id: '${job.entityType}_${job.entityId}',
          entityType: job.entityType,
          entityId: job.entityId,
          remoteDocumentId: job.entityId,
          syncedAt: now,
        ),
      );

      await (database.update(database.syncQueue)
        ..where((item) => item.id.equals(job.id)))
          .write(
        const SyncQueueCompanion(
          status: Value('SYNCED'),
          lastError: Value(null),
        ),
      );
    });
  }

  Future<void> _markJobFailed(
      SyncQueueData job,
      Object error,
      ) async {
    await (database.update(database.syncQueue)
      ..where((item) => item.id.equals(job.id)))
        .write(
      SyncQueueCompanion(
        attempts: Value(job.attempts + 1),
        status: const Value('FAILED'),
        lastError: Value(error.toString()),
      ),
    );
  }

  Future<void> _refreshLocalSyncStatuses(String ownerUid) async {
    final allJobs = await database.select(database.syncQueue).get();

    final pendingCustomerIds = <String>{};
    final pendingTransactionIds = <String>{};
    final pendingCorrectionIds = <String>{};
    final pendingCorrectionTransactionIds = <String>{};

    for (final job in allJobs) {
      if (job.status == 'SYNCED') continue;

      try {
        final payload = _decodePayload(job.payloadJson);

        if (payload['ownerUid'] != ownerUid) continue;

        switch (job.entityType) {
          case 'CUSTOMER':
            pendingCustomerIds.add(job.entityId);
            break;

          case 'TRANSACTION':
            pendingTransactionIds.add(job.entityId);
            break;

          case 'CORRECTION':
            pendingCorrectionIds.add(job.entityId);

            final transactionId =
            payload['transactionId'] as String?;

            if (transactionId != null) {
              pendingCorrectionTransactionIds.add(transactionId);
            }
            break;
        }
      } catch (_) {
        // Ignore malformed queue payloads.
      }
    }

    final customers = await (database.select(database.customers)
      ..where((customer) => customer.ownerUid.equals(ownerUid)))
        .get();

    for (final customer in customers) {
      final status = pendingCustomerIds.contains(customer.id)
          ? 'PENDING_SYNC'
          : 'SYNCED';

      await (database.update(database.customers)
        ..where((item) => item.id.equals(customer.id)))
          .write(
        CustomersCompanion(
          syncStatus: Value(status),
        ),
      );
    }

    final transactions =
    await (database.select(database.ledgerTransactions)
      ..where((transaction) =>
          transaction.ownerUid.equals(ownerUid)))
        .get();

    final transactionIds =
    transactions.map((transaction) => transaction.id).toList();

    for (final transaction in transactions) {
      final hasPendingJob =
          pendingTransactionIds.contains(transaction.id) ||
              pendingCorrectionTransactionIds.contains(transaction.id);

      await (database.update(database.ledgerTransactions)
        ..where((item) => item.id.equals(transaction.id)))
          .write(
        LedgerTransactionsCompanion(
          syncStatus: Value(
            hasPendingJob ? 'PENDING_SYNC' : 'SYNCED',
          ),
        ),
      );
    }

    if (transactionIds.isNotEmpty) {
      final corrections =
      await (database.select(database.corrections)
        ..where((correction) =>
            correction.transactionId.isIn(transactionIds)))
          .get();

      for (final correction in corrections) {
        final status = pendingCorrectionIds.contains(correction.id)
            ? 'PENDING_SYNC'
            : 'SYNCED';

        await (database.update(database.corrections)
          ..where((item) => item.id.equals(correction.id)))
            .write(
          CorrectionsCompanion(
            syncStatus: Value(status),
          ),
        );
      }
    }
  }
}
