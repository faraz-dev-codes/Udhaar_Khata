
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:udhaar_khata/core/database/app_database.dart' hide Customer;
import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';
import 'package:udhaar_khata/features/customers/domain/repositories/customer_repository.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  final AppDatabase database;

  CustomerRepositoryImpl({required this.database});

  @override
  Future<void> addCustomer(Customer customer) async {
    await database.transaction(() async {
      await database.into(database.customers).insert(
        CustomersCompanion.insert(
          id: customer.id,
          ownerUid: customer.ownerUid,
          name: customer.name,
          phone: Value(customer.phone),
          address: Value(customer.address),
          notes: Value(customer.notes),
          createdAt: customer.createdAt,
          updatedAt: customer.updatedAt,
          isDeleted: Value(false),
          syncStatus: const Value('PENDING_SYNC'),
        ),
      );

      await _addSyncJob(customer, 'CREATE');
    });
  }

  @override
  Future<List<Customer>> getCustomers(String ownerUid) async {
    final query = database.select(database.customers)
      ..where((c) =>
      c.ownerUid.equals(ownerUid) &
      c.isDeleted.equals(false))
      ..orderBy([
            (c) => OrderingTerm.asc(c.name),
      ]);

    final rows = await query.get();

    return rows.map(_toCustomer).toList();
  }

  @override
  Stream<List<Customer>> watchCustomers(String ownerUid) {
    final query = database.select(database.customers)
      ..where((c) =>
      c.ownerUid.equals(ownerUid) &
      c.isDeleted.equals(false))
      ..orderBy([
            (c) => OrderingTerm.asc(c.name),
      ]);

    return query.watch().map(
          (rows) => rows.map(_toCustomer).toList(),
    );
  }

  @override
  Future<void> updateCustomer(Customer customer) async {
    await database.transaction(() async {
      final updatedRows = await (database.update(
        database.customers,
      )..where((c) =>
      c.id.equals(customer.id) &
      c.ownerUid.equals(customer.ownerUid)))
          .write(
        CustomersCompanion(
          name: Value(customer.name),
          phone: Value(customer.phone),
          address: Value(customer.address),
          notes: Value(customer.notes),
          updatedAt: Value(customer.updatedAt),
          syncStatus: const Value('PENDING_SYNC'),
        ),
      );

      if (updatedRows == 0) {
        throw StateError('Customer not found.');
      }

      await _addSyncJob(customer, 'UPDATE');
    });
  }

  @override
  Future<void> deleteCustomer(String id, String ownerUid) async {
    await database.transaction(() async {
      final now = DateTime.now();

      final updatedRows = await (database.update(
        database.customers,
      )..where((c) =>
      c.id.equals(id) &
      c.ownerUid.equals(ownerUid)))
          .write(
        CustomersCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          syncStatus: const Value('PENDING_SYNC'),
        ),
      );

      if (updatedRows == 0) {
        throw StateError('Customer not found.');
      }

      final rows = await (database.select(
        database.customers,
      )..where((c) =>
      c.id.equals(id) &
      c.ownerUid.equals(ownerUid))).get();

      if (rows.isNotEmpty) {
        await _addSyncJob(_toCustomer(rows.first), 'DELETE');
      }
    });
  }

  Customer _toCustomer(dynamic row) {
    return Customer(
      id: row.id,
      ownerUid: row.ownerUid,
      name: row.name,
      phone: row.phone,
      address: row.address,
      notes: row.notes,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      syncStatus: row.syncStatus,
    );
  }

  Future<void> _addSyncJob(
      Customer customer,
      String operation,
      ) async {
    final payload = {
      'id': customer.id,
      'ownerUid': customer.ownerUid,
      'name': customer.name,
      'phone': customer.phone,
      'address': customer.address,
      'notes': customer.notes,
      'createdAt': customer.createdAt.toIso8601String(),
      'updatedAt': customer.updatedAt.toIso8601String(),
      'isDeleted': customer.isDeleted,
    };

    await database.into(database.syncQueue).insert(
      SyncQueueCompanion.insert(
        id: '$operation-${customer.id}-${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'CUSTOMER',
        entityId: customer.id,
        operation: operation,
        payloadJson: jsonEncode(payload),
        createdAt: DateTime.now(),
      ),
    );
  }
}
