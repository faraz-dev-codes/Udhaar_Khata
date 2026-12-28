
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:udhaar_khata/core/database/app_database.dart' hide Customer;
import 'package:udhaar_khata/features/customers/data/repositories/customer_repository_impl.dart';
import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';

void main() {
  late AppDatabase database;
  late CustomerRepositoryImpl repository;

  setUp(() {
    database = AppDatabase(
      executor: NativeDatabase.memory(),
    );

    repository = CustomerRepositoryImpl(
      database: database,
    );
  });

  tearDown(() async {
    await database.close();
  });

  Customer createCustomer({
    String id = 'customer-1',
    String ownerUid = 'owner-1',
    String name = 'Ali',
  }) {
    final now = DateTime.now();

    return Customer(
      id: id,
      ownerUid: ownerUid,
      name: name,
      phone: '03001234567',
      address: 'Lahore',
      notes: 'Regular customer',
      createdAt: now,
      updatedAt: now,
    );
  }

  test('Add and retrieve a customer', () async {
    final customer = createCustomer();

    await repository.addCustomer(customer);

    final customers = await repository.getCustomers('owner-1');

    expect(customers.length, 1);
    expect(customers.first.name, 'Ali');
  });

  test('Customers are isolated by owner', () async {
    await repository.addCustomer(createCustomer(
      id: 'customer-1',
      ownerUid: 'owner-1',
    ));

    await repository.addCustomer(createCustomer(
      id: 'customer-2',
      ownerUid: 'owner-2',
      name: 'Ahmed',
    ));

    final owner1Customers =
    await repository.getCustomers('owner-1');

    final owner2Customers =
    await repository.getCustomers('owner-2');

    expect(owner1Customers.length, 1);
    expect(owner2Customers.length, 1);

    expect(owner1Customers.first.name, 'Ali');
    expect(owner2Customers.first.name, 'Ahmed');
  });

  test('Adding a customer creates a sync queue entry', () async {
    await repository.addCustomer(createCustomer());

    final syncJobs = await database.select(
      database.syncQueue,
    ).get();

    expect(syncJobs.length, 1);
    expect(syncJobs.first.entityType, 'CUSTOMER');
    expect(syncJobs.first.operation, 'CREATE');
    expect(syncJobs.first.status, 'PENDING');
  });

  test('Update customer details', () async {
    final customer = createCustomer();

    await repository.addCustomer(customer);

    final updatedCustomer = Customer(
      id: customer.id,
      ownerUid: customer.ownerUid,
      name: 'Ali Khan',
      phone: customer.phone,
      address: customer.address,
      notes: customer.notes,
      createdAt: customer.createdAt,
      updatedAt: DateTime.now(),
    );

    await repository.updateCustomer(updatedCustomer);

    final customers = await repository.getCustomers('owner-1');

    expect(customers.length, 1);
    expect(customers.first.name, 'Ali Khan');
  });

  test('Delete customer using soft delete', () async {
    await repository.addCustomer(createCustomer());

    await repository.deleteCustomer('customer-1', 'owner-1');

    final customers = await repository.getCustomers('owner-1');

    expect(customers, isEmpty);

    final storedRows = await database.select(
      database.customers,
    ).get();

    expect(storedRows.length, 1);
    expect(storedRows.first.isDeleted, true);
  });
}
